; ===========================================================================
; txed64 - a text and BASIC editor (docs/EDITOR.md), the TPA build
;
;   TXED64 ["]NAME["][,P|,S|,U] [/Dn]
;
; The text is the BASIC program at TXTTAB ($0801), in BASIC's own format:
; a PRG is a BASIC program, tokenized, with its line numbers shown; a SEQ
; or USR file is text, one line per program line, numbers hidden. The
; editor copies itself to $7400 at the start (STARTUP) and runs there, so
; the text has $0801-$73FF. The line with the cursor is edited in lbuf,
; spelled out, and put back (tokenized for BASIC) when the cursor leaves it.
;
; The first version: the cursor anywhere, typing (inserts), DEL, RETURN
; (splits; for BASIC the new line numbered), long lines wrapped, C= + S
; save, C= + O open, C= + Q quit (back to BASIC or the shell), INST (the
; next key as its code). The ROM font, the screen as it is.
; ===========================================================================

        .include "sys.inc"
        .include "proginfo.inc"
        .include "version.inc"
ULT_XDOS = 1                    ; (xdos64's stub: fx_quit on quitting)
        .include "ultapi.inc"
QUIT_FX  = $C600                ; its 6 pages lent: the end of EDITOR's
                                ;  scratch (TAPE), dead by then
THEME_MODES = 3                 ; light and dark (theme.inc)
        .include "theme.inc"

SCREEN  = $0400
COLRAM  = $D800
SPR_DATA = P2_SPRITE             ; the pointer: block 11 (MEM_P2FREE)
CIA1_PRA = $DC00
TROW    = 1                     ; the text's first row
NROWS   = 22                    ; text rows: 1-22
BROW    = 23                    ; the buttons
VIC_BORDER = $D020
VIC_BG0 = $D021
SROW    = 24                    ; the status line
MAXL    = 250                   ; a line's length, at most (stored)
NKW     = 76                    ; BASIC's keywords (tokens $80-$CB)
PAGE    = 20                    ; lines a page (F3, F5)
                                ; tw: the text's columns, 40, or 39 with
                                ; the scroll bar (the lines wrap again)
SB_COL  = 39                    ; the scroll bar: column 39 of the text
SB_TRACK = NROWS-2              ;  rows, the arrows at its ends
SB_DELAY = 20                   ; frames before a held button repeats
SB_REP  = 3                     ;  then a step every 3 frames

KEY_RET   = $0D
KEY_SRET  = $8D
KEY_DOWN  = $11
KEY_UP    = $91
KEY_RIGHT = $1D
KEY_LEFT  = $9D
KEY_HOME  = $13
KEY_CLR   = $93
KEY_LOWER = $0E                 ; CHR$(14): the lower and upper case set
KEY_UPPER = $8E                 ; CHR$(142): upper case and graphics
KEY_DEL   = $14
KEY_INST  = $94
KEY_STOP  = $03
KEY_F3    = $86
KEY_F5    = $87
KEY_F1    = $85
LINES_ADDR = $A000              ; a new lines file's load address
CBM_S     = $AE                 ; C= + a letter, as GETIN gives them
CBM_O     = $B9
CBM_Q     = $AB
CBM_N     = $AA
CBM_R     = $B2

TOK_REM   = $8F
TOK_DATA  = $83
TOK_PRINT = $99

        .segment "ZEROPAGE"
r:      .res 2
s:      .res 2
scr:    .res 2
w:      .res 2

        .segment "ZP2": zeropage
p:      .res 2
q:      .res 2

        .segment "ZP3": zeropage        ; BASIC's number work area
cur:    .res 2                  ; the cursor's line (its record)
top:    .res 2                  ; the first line on the screen

        .segment "LOADADDR"
        .word $0801

        .include "txed64.r64.inc"      ; (its resource lines: an app, TXED64.R64)
        .segment "EXEHDR"               ; 10 SYS 2061
        prog_info "+PNCEIDAFKLH #TEI"

; ---------------------------------------------------------------------------
; The start: the editor to $7400, then main

        .import __CODE_LOAD__, __CODE_RUN__, __CODE_SIZE__
        .import __RODATA_LOAD__, __RODATA_RUN__, __RODATA_SIZE__
        .import __BSS_RUN__, __BSS_SIZE__
        .import __CHCODE_LOAD__, __CHCODE_RUN__, __CHCODE_SIZE__
        .import __FCODE_LOAD__, __FCODE_RUN__, __FCODE_SIZE__
ED_PAGES = >(__CODE_SIZE__ + __RODATA_SIZE__) + 1
TEXT_END = __CODE_RUN__         ; the text stays below the editor

        .segment "STARTUP"
        lda #<__CODE_LOAD__
        sta p
        lda #>__CODE_LOAD__
        sta p+1
        lda #<__CODE_RUN__
        sta q
        lda #>__CODE_RUN__
        sta q+1
        ldx #ED_PAGES
        ldy #0
:       lda (p),y
        sta (q),y
        iny
        bne :-
        inc p+1
        inc q+1
        dex
        bne :-
        lda #<__CHCODE_LOAD__   ; the file chooser: under BASIC's ROM
        sta p                   ; (written there with the ROM in)
        lda #>__CHCODE_LOAD__
        sta p+1
        lda #<__CHCODE_RUN__
        sta q
        lda #>__CHCODE_RUN__
        sta q+1
        ldx #>__CHCODE_SIZE__ + 1
        ldy #0
:       lda (p),y
        sta (q),y
        iny
        bne :-
        inc p+1
        inc q+1
        dex
        bne :-
        lda #<__FCODE_LOAD__    ; (0.81) the file API's code to EDITOR
        sta p
        lda #>__FCODE_LOAD__
        sta p+1
        lda #<__FCODE_RUN__
        sta q
        lda #>__FCODE_RUN__
        sta q+1
        ldx #>__FCODE_SIZE__ + 1
        ldy #0
:       lda (p),y
        sta (q),y
        iny
        bne :-
        inc p+1
        inc q+1
        dex
        bne :-
        lda #<__BSS_RUN__       ; the variables cleared: RAM is not zero
        sta p                   ; on every machine (the U64's is not)
        lda #>__BSS_RUN__
        sta p+1
        ldx #>__BSS_SIZE__ + 1
        lda #0
        tay
:       sta (p),y
        iny
        bne :-
        inc p+1
        dex
        bne :-
        jmp main

        .segment "CODE"

; ---------------------------------------------------------------------------
; main

main:   lda VIC_BORDER              ; Minibench's colours (theme.inc): grey
        sta old_border              ; border, black ink on each cell's
        lda VIC_BG0                 ; paper (the text reversed)
        sta old_bg
        lda MEMSIZ              ; BASIC's top lowered to the editor (the
        sta old_mem             ;  strings of a program run with C= + R
        lda MEMSIZ+1            ;  below it), put back on quitting
        sta old_mem+1
        lda #<TEXT_END
        sta MEMSIZ
        sta FRETOP
        lda #>TEXT_END
        sta MEMSIZ+1
        sta FRETOP+1
        jsr ed_screen
        jsr kw_init
        lda FA                  ; the drive it came from
        cmp #8
        bcs :+
        lda #8
:       sta dev
        sta app_drv             ; (feedback.inc: FBLINE from there)
        jsr fc_find             ; (0.81) the file API: the library or the stub
        lda #0
        sta flen
        sta ftype
        sta mode
        sta numd
        sta msg
        sta tcbm
        sta hoff
        sta in_opts
        sta hexn
        lda #1                  ; long lines wrap
        sta wrap
        lda #40                 ; all 40 columns (39 with the scroll bar)
        sta tw
        lda #0
        lda #<LINES_ADDR
        sta laddr
        lda #>LINES_ADDR
        sta laddr+1
        lda #0
        sta ins_arm
        jsr parse_args
        jsr new_text
        lda flen
        beq :+
        jsr load_file
:       jsr ensure_line
        jsr text_home
        lda #0
        sta dirty

        jsr full
loop:   jsr draw                ; the screen
        lda #1                  ; a click ends the wait too
        sta want_click
        jsr getkey
        ldx #0
        stx want_click
        stx msg
        tax
        beq loop                ; (a click, done)
        jsr dispatch
        jmp loop

; ed_screen: the editor's screen: its colours, cleared, the mouse, no
; KERNAL cursor, the lower and upper case set (at the start, and back
; from a program run with C= + R)
ed_screen:
        lda #COL_FRAME
        sta VIC_BORDER
        lda #COL_INK
        sta VIC_BG0
        jsr CLSR                ; ("LOADING ..." and the rest gone)
        jsr mouse_init          ; the mouse from where it is now
        lda #1                  ; no KERNAL cursor
        sta BLNSW
        lda #KEY_LOWER          ; the lower and upper case set (SHIFT + C=
        jsr CHROUT              ; switches it)
        lda #0
        sta MODE
        rts

; k_run: C= + R: the BASIC program run; when it ends the editor comes
; back (rn_hook): at the same place, or at the line of an error
k_run:  lda mode
        cmp #1
        beq :+
        lda #M_NOTB
        sta msg
        rts
:       jsr commit
        bcs @r
        ldx #1
:       lda cur,x               ; (cur, top: BASIC's number work area)
        sta rn_cur,x
        lda top,x
        sta rn_top,x
        lda IERROR,x
        sta rn_old,x
        dex
        bpl :-
        lda #<rn_hook           ; READY and errors come to the editor
        sta IERROR
        lda #>rn_hook
        sta IERROR+1
        jsr to_basic
        jsr RUNC
        jsr STXTPT
        jmp NEWSTT
@r:     rts

; rn_hook: the program ended: X $80 READY (RUN/STOP + RESTORE too), else
; the error's number. Its screen stays until a key (PRESS A KEY under
; what it printed), then the editor
rn_hook:
        stx rn_err
        ldx #$FF
        txs
        jsr CLRCHN              ; (an error in the middle of I/O)
        lda #0                  ; PRESS A KEY on a line of its own, in
        sta QTSW                ;  reverse, the program's screen as it
        sta INSRT               ;  left it
        lda PNTR
        beq :+
        lda #13
        jsr CHROUT
:       ldx #0
:       lda txt_pak,x
        beq :+
        jsr CHROUT
        inx
        bne :-
:       cli
        lda #0                  ; (the keys typed before dropped)
        sta NDX
:       jsr GETIN
        beq :-
        lda rn_old
        sta IERROR
        lda rn_old+1
        sta IERROR+1
        jsr ed_screen
        ldx #1
:       lda rn_cur,x
        sta cur,x
        lda rn_top,x
        sta top,x
        dex
        bpl :-
        ldx rn_err
        bpl :+
        jmp @back
:       lda TXTTAB              ; an error: the line BASIC was reading (the
        sta cur                 ;  last one starting before TXTPTR)
        lda TXTTAB+1
        sta cur+1
        lda #0
        sta idx
        sta idx+1
        sta cpos
@find:  ldy #1
        lda (cur),y             ; the next line's address
        tax
        dey
        lda (cur),y
        cmp TXTPTR
        txa
        sbc TXTPTR+1
        bcs @at                 ; past TXTPTR: this one
        lda (cur),y
        stx cur+1
        sta cur
        jsr inc_idx
        jmp @find
@at:    lda cur
        sta top
        lda cur+1
        sta top+1
        ldy #0                  ; the message: BASIC's words, the line
        lda rn_err
        asl a
        tax
        lda ERRPTRS-2,x
        sta w
        lda ERRPTRS-1,x
        sta w+1
:       lda (w),y
        and #$7F
        sta sbuf,y
        lda (w),y
        iny
        asl a
        bcc :-
        ldx #0
:       lda txt_errin,x
        sta sbuf,y
        iny
        inx
        cpx #txt_errin_len
        bcc :-
        sty rn_err
        ldy #2
        lda (cur),y
        pha
        iny
        lda (cur),y
        tax
        pla
        jsr numtxt
        ldy rn_err
        ldx #0
:       lda dig,x
        sta sbuf,y
        beq :+
        iny
        inx
        bne :-
:       lda #M_DOS
        sta msg
@back:  jsr load_line
        jsr full
        jmp loop

; getkey: A = a key; c_held set when C= was held (or tcbm, for tests).
; Waits a frame at a time, moving the mouse pointer; with want_click set
; a click is handled (t_click) and A = 0 is returned. While a mouse button
; (or anything in port 1) is pressed, and a few frames after, keys are
; dropped: the KERNAL's scan reads those lines as keys.
getkey: jsr gk_once
        bne :+
        lda TIME+2              ; none: the next frame (the jiffy clock)
@w:     cmp TIME+2
        beq @w
        bne getkey
:       rts
; gk_once: the ports, the mouse, then a key if there is one (A, Z clear)
gk_once:
        jsr read_ports
        lda in_p1               ; port 1 (a mouse button) pressed: its
        beq :+                  ; keys dropped at once and a few frames
        lda #4                  ; after (the fire line reads as SPACE)
        sta hold
        lda #0
        sta NDX
:       jsr mouse_poll
        bcc :+
        lda want_click
        beq :+
        jsr t_click
        pla                     ; (out of getkey too: A = 0)
        pla
        lda #0
        rts
:       lda hold
        beq :+
        dec hold
        lda #0
        sta NDX
        rts                     ; (Z set: none)
:       jsr GETIN
.ifdef FEEDBACK
        jsr fb_key              ; C= + B, C= + @: feedback
.endif
        beq @r
        pha
        lda SHFLAG
        and #2
        ora tcbm
        sta c_held
        lda #0
        sta tcbm
        pla
@r:     rts

; dispatch: the key in A
dispatch:
        sta key
        lda ins_arm             ; INST: this key as its code
        beq @cmd
        lda #0
        sta ins_arm
        lda key
        cmp #KEY_INST           ; (INST again or RUN/STOP: cancelled)
        beq :+
        cmp #KEY_STOP
        bne @code
:       lda #0
        sta ins_code
        rts
@code:  jmp k_char
@cmd:   lda c_held              ; C= + a letter: a command, outside quotes
        beq @keys
        jsr in_quotes
        bcs @keys
        lda key
        cmp #CBM_S
        bne :+
        jmp k_save
:       cmp #CBM_O
        bne :+
        jmp k_open
:       cmp #CBM_Q
        bne :+
        jmp k_quit
:       cmp #CBM_R
        bne :+
        jmp k_run
:       cmp #CBM_N
        bne @keys
        jmp k_new
@keys:  lda key
        ldx #0
:       cmp keys,x
        beq @k
        inx
        cpx #NKEYS
        bcc :-
        jmp k_char
@k:     txa
        asl a
        tax
        lda kjump+1,x
        pha
        lda kjump,x
        pha
@r:     rts

keys:   .byte KEY_RIGHT, KEY_LEFT, KEY_DOWN, KEY_UP, KEY_HOME, KEY_CLR
        .byte KEY_DEL, KEY_INST, KEY_RET, KEY_SRET, KEY_F3, KEY_F5, KEY_STOP
        .byte KEY_F1
NKEYS = * - keys
kjump:  .word k_right-1, k_left-1, k_down-1, k_up-1, k_home-1, k_clr-1
        .word k_del-1, k_inst-1, k_ret-1, k_ret-1, k_pgup-1, k_pgdn-1
        .word k_stop-1, k_opts-1

k_none: rts

; ---------------------------------------------------------------------------
; Keys: moving

k_right:
        lda c_held              ; C= + CRSR right: the line's end (END)
        beq :+
        lda llen
        sta cpos
        rts
:       lda cpos
        cmp llen
        bcs :+
        inc cpos
        rts
:       jsr go_next
        bcs :+
        lda #0
        sta cpos
:       rts

k_left: lda cpos
        beq :+
        dec cpos
        rts
:       jsr go_prev
        bcs :+
        lda llen
        sta cpos
:       rts

; k_down: a row down: in a long line its next row, else the next line
k_down: lda cpos
        jsr div40               ; A = row, X = column
        stx col
        sta tmp
        lda llen
        jsr div40
        cmp tmp                 ; the last row of the line?
        beq @next
        lda cpos
        clc
        adc tw
        bcs :+                  ; (past 255: the end)
        cmp llen
        bcc :++
:       lda llen
:       sta cpos
        rts
@next:  jsr go_next
        bcs @r
        lda col
        jmp clamp
@r:     rts

k_up:   lda cpos
        jsr div40
        stx col
        cmp #0
        beq @prev
        lda cpos
        sec
        sbc tw
        sta cpos
        rts
@prev:  jsr go_prev
        bcs @r
        lda llen                ; its last row, the same column
        jsr div40
        tax
        lda #0
:       dex
        bmi :+
        clc
        adc tw
        bne :-
:       clc
        adc col
        bcs :+
        jmp clamp
:       lda llen
        sta cpos
@r:     rts

; clamp: cpos = A, at most llen
clamp:  cmp llen
        bcc :+
        lda llen
:       sta cpos
        rts

k_home: lda #0
        sta cpos
        rts

k_clr:  jsr commit
        bcs :+
        jsr text_home
        jsr full
:       rts

; k_pgdn: a page down; the top line goes down as many lines as the
; cursor, so the screen is drawn once (V0.04: it was drawn again for each
; line the cursor was below it)
k_pgdn: lda #PAGE
        sta cnt
:       jsr go_next
        bcs :+
        ldy #0                  ; (top is at or above cur: it has a next)
        lda (top),y
        tax
        iny
        lda (top),y
        stx top
        sta top+1
        dec cnt
        bne :-
:       lda #0
        sta cpos
        jmp full

; k_pgup: a page up: the line PAGE before, found in one walk from the
; start (V0.04: go_prev walked from the start for each line)
k_pgup: jsr commit
        bcs @r
        lda idx
        sec
        sbc #PAGE
        tax
        lda idx+1
        sbc #0
        bcs :+
        lda #0                  ; fewer: the first line
        tax
:       stx idx
        sta idx+1
        stx pg_n
        sta pg_n+1
        lda TXTTAB
        sta cur
        lda TXTTAB+1
        sta cur+1
@w:     lda pg_n
        ora pg_n+1
        beq @d
        ldy #0
        lda (cur),y
        tax
        iny
        lda (cur),y
        stx cur
        sta cur+1
        lda pg_n
        bne :+
        dec pg_n+1
:       dec pg_n
        jmp @w
@d:     lda #0
        sta cpos
        lda cur                 ; the line at the top
        sta top
        lda cur+1
        sta top+1
        jsr load_line
        jmp full
@r:     rts

; ---------------------------------------------------------------------------
; Keys: editing

; k_char: a character typed: inserted at the cursor
k_char: lda ins_code            ; (INST: any code)
        bne :+
        lda key
        cmp #$20
        bcc @no
        cmp #$80
        bcc :+
        cmp #$A0
        bcc @no
:       lda #0
        sta ins_code
        lda llen
        cmp #MAXL
        bcs @full
        lda mode                ; a digit typed in the spaces before a
        beq @ins                ; line's number (right-aligned): put in
        lda key                 ; front of the number, a space less
        jsr ndig
        bcs @ins
        ldx #0
:       cpx llen
        bcs @ins
        lda lbuf,x
        cmp #' '
        bne :+
        inx
        bne :-
:       txa
        beq @ins
        cpx cpos
        bcc @ins
        dex
        stx cpos
        ldx #0
:       lda lbuf+1,x
        sta lbuf,x
        inx
        cpx llen
        bcc :-
        dec llen
@ins:   ldx llen                ; make room
:       cpx cpos
        beq :+
        lda lbuf-1,x
        sta lbuf,x
        dex
        bne :-
:       lda key
        ldx cpos
        sta lbuf,x
        inc llen
        inc cpos
        jmp changed
@full:  lda #M_LONG
        sta msg
@no:    rts

k_inst: lda #1
        sta ins_arm
        sta ins_code
        lda #M_CODE
        sta msg
        rts

; k_del: the character before the cursor; at a line's start, the line
; joined to the one before
k_del:  lda cpos
        beq @join
        ldx cpos
:       cpx llen
        bcs :+
        lda lbuf,x
        sta lbuf-1,x
        inx
        bne :-
:       dec llen
        dec cpos
        jmp changed
@join:  lda cur                 ; the first line: nothing
        cmp TXTTAB
        bne :+
        lda cur+1
        cmp TXTTAB+1
        bne :+
        rts
:       ldx #0                  ; this line's text, kept
:       cpx llen
        bcs :+
        lda lbuf,x
        sta jbuf,x
        inx
        bne :-
:       stx jlen
        jsr find_prev           ; the line before
        lda p
        sta pv
        lda p+1
        sta pv+1
        lda cur
        sta s
        lda cur+1
        sta s+1
        jsr rec_size            ; this line out
        sta osize
        lda #0
        sta nsize
        jsr replace
        jsr relink
        lda top                 ; it was the top line: the one before is
        cmp cur                 ; (top is never after cur)
        bne :+
        lda top+1
        cmp cur+1
        bne :+
        lda pv
        sta top
        lda pv+1
        sta top+1
:       lda pv
        sta cur
        lda pv+1
        sta cur+1
        jsr dec_idx
        jsr load_line
        lda llen
        sta cpos
        ldx #0                  ; the text after it
:       cpx jlen
        bcs :+
        ldy llen
        cpy #MAXL
        bcs @cut
        lda jbuf,x
        sta lbuf,y
        inc llen
        inx
        bne :-
@cut:   lda #M_LONG
        sta msg
:       jsr changed
        jmp full
@r:     rts

; k_ret: RETURN: the line split at the cursor; for BASIC the new line gets
; a number: the one before plus the step between the two before it (10
; when there is none)
k_ret:  ldx cpos                ; the rest, kept
        ldy #0
:       cpx llen
        bcs :+
        lda lbuf,x
        sta jbuf,y
        inx
        iny
        bne :-
:       sty jlen
        lda cpos
        sta llen
        lda #1
        sta ldirty
        lda mode                ; TEXT, the cursor not at the end: the rest
        bne @c                  ; (below) keeps the line's number, the part
        lda jlen                ; before it gets 0 (renum: the one before's
        beq @c                  ; + 1), so a line typed above one keeps
        lda lnum                ; GOTO's line where it was
        pha
        lda lnum+1
        pha
        lda #0
        sta lnum
        sta lnum+1
        jsr commit
        pla
        sta lnum+1
        pla
        sta lnum
        bcc @n
        rts
@c:     jsr commit              ; this line, up to the cursor
        bcc @n
        rts
@n:     lda lnum                ; the new line's number
        sta nnum
        lda lnum+1
        sta nnum+1
        lda mode
        beq @ins
        jsr step                ; nnum += the step
@ins:   jsr next_addr           ; the new line goes after this one: an
        lda q                   ; empty record there
        sta cur
        sta s
        lda q+1
        sta cur+1
        sta s+1
        lda #0
        sta osize
        lda #5
        sta nsize
        jsr replace
        bcc :+
        jmp @mem
:       ldy #0
        lda #$FF                ; (a link; relink sets it)
        sta (cur),y
        iny
        sta (cur),y
        iny
        lda nnum
        sta (cur),y
        iny
        lda nnum+1
        sta (cur),y
        iny
        lda #0
        sta (cur),y
        jsr relink
        jsr inc_idx
        lda nnum
        sta lnum
        lda nnum+1
        sta lnum+1
        lda #0                  ; its text: the number (BASIC), the rest
        sta llen
        lda mode
        beq :+
        lda nnum
        ldx nnum+1
        jsr lnumtxt
        ldx #0
@d:     lda dig,x
        beq :+
        ldy llen
        sta lbuf,y
        inc llen
        inx
        bne @d
:       lda mode
        beq :+
        ldy llen
        lda #' '
        sta lbuf,y
        inc llen
:       lda llen
        sta cpos
        ldx #0
:       cpx jlen
        bcs :+
        ldy llen
        cpy #MAXL
        bcs :+
        lda jbuf,x
        sta lbuf,y
        inc llen
        inx
        bne :-
:       jsr changed
        jmp full
@mem:   lda #M_MEM
        sta msg
        jmp full

; step: nnum = lnum + the step (lnum - the line before's number when that
; is not more; 10 otherwise), at most 63999
step:   lda #10
        sta tmp
        lda #0
        sta tmp+1
        lda cur
        cmp TXTTAB
        bne :+
        lda cur+1
        cmp TXTTAB+1
        beq @add
:       jsr find_prev
        ldy #2
        lda lnum
        sec
        sbc (p),y
        sta w
        iny
        lda lnum+1
        sbc (p),y
        bcc @add                ; the numbers go down
        sta tmp+1
        lda w
        sta tmp
@add:   lda nnum
        clc
        adc tmp
        sta nnum
        lda nnum+1
        adc tmp+1
        sta nnum+1
        bcs @max
        cmp #>64000
        bcc @r
        bne @max
        lda nnum
        cmp #<64000
        bcc @r
@max:   lda #<63999
        sta nnum
        lda #>63999
        sta nnum+1
@r:     rts

; changed: the line and the text have changes
changed:
        lda #1
        sta ldirty
        sta dirty
        rts

; full: the whole screen drawn again
full:   lda #1
        sta rflag
        rts

; ---------------------------------------------------------------------------
; Keys: files

k_save: jsr commit
        bcs @r
        lda #<txt_saveas
        ldx #>txt_saveas
        jsr ask_name            ; the name, the current one there
        bcs @r
        jsr save_file
@r:     jmp full

k_open: jsr ask_save            ; unsaved changes first
        bcs @r
        lda flen                ; (an empty name to type; kept when
        pha                     ; cancelled)
        lda ftype
        pha
        jsr choose              ; the file chooser
        bcc :+
        pla
        sta ftype
        pla
        sta flen
        jmp full
:       pla
        pla
        jsr new_text
        jsr load_file
        jsr ensure_line
        jsr text_home
        lda #0
        sta dirty
@r:     jmp full

k_new:  jsr ask_save
        bcs :+
        lda #0
        sta flen
        sta ftype
        sta dirty
        jsr new_text
        jsr ensure_line
        jsr text_home
:       jmp full

; k_quit: back to BASIC (or the shell that ran the editor): the text stays
; as the BASIC program
; k_stop: RUN/STOP: quit when nothing is unsaved, else say how
k_stop: jsr commit
        bcs :+
        lda dirty
        beq k_exit
        lda #M_STOP
        sta msg
:       rts

k_quit: jsr ask_save
        bcs k_full
k_exit: jsr commit
        lda old_mem             ; BASIC's top as it was
        sta MEMSIZ
        sta FRETOP
        lda old_mem+1
        sta MEMSIZ+1
        sta FRETOP+1
        lda MEM_NUCLEUS         ; xdos64 there: the TV switched off
        cmp #'X'                ;  (fx_quit; the IRQ off after it, on
        bne :+                  ;  again in to_basic)
        lda MEM_NUCLEUS+1
        cmp #'D'
        bne :+
        xfq QUIT_FX
:       jsr to_basic
        ldx #$80                ; READY (through the shell's hook)
        jmp (IERROR)
; to_basic: the screen as BASIC's: the pointer off, no variables, the
; KERNAL's cursor and colours, upper case, cleared
to_basic:
        lda #0                  ; the pointer off
        sta VIC_SPREN
        lda VARTAB              ; no variables
        sta ARYTAB
        sta STREND
        lda VARTAB+1
        sta ARYTAB+1
        sta STREND+1
        sei                     ; the KERNAL's cursor: still off (BASIC's
        lda #0                  ; input turns it on), not shown, and the
        sta BLNON               ; colour under it the ink's: else its first
        lda COLOR               ; blink keeps a colour of the editor's
        sta GDCOL               ; screen (a white cursor in the shell)
        cli
        lda old_border          ; BASIC's colours and set again
        sta VIC_BORDER
        lda old_bg
        sta VIC_BG0
        lda #KEY_UPPER
        jsr CHROUT
        lda #KEY_CLR
        jmp CHROUT
k_full: jmp full

; ask_save: unsaved changes: save them? Y saves (carry clear when saved),
; N goes on, RUN/STOP stays (carry set)
ask_save:
        jsr commit
        bcs @no
        lda dirty
        beq @ok
        lda #<txt_ask
        ldx #>txt_ask
        jsr status_txt
:       jsr getkey
        cmp #'N'
        beq @ok
        cmp #KEY_STOP
        beq @no
        cmp #'Y'
        bne :-
        lda #<txt_saveas
        ldx #>txt_saveas
        jsr ask_name
        bcs @no
        jsr save_file
        lda dirty               ; (not saved: stays)
        bne @no
@ok:    clc
        rts
@no:    sec
        rts

; ---------------------------------------------------------------------------
; Lines

; text_home: the cursor on the first line
text_home:
        lda TXTTAB
        sta cur
        sta top
        lda TXTTAB+1
        sta cur+1
        sta top+1
        lda #0
        sta idx
        sta idx+1
        sta cpos
        jsr full
        jsr load_line
        ; (falls into num_end)

; num_end: in LINES and BASIC the cursor after the line's number and its
; space, where the text starts (0.34: at column 0 it was in the spaces
; before the number, so what was typed went in front of it, "10" left
; at the line's end)
num_end:
        lda mode
        beq @r
        ldx #0
:       cpx llen                ; the spaces
        bcs @at
        lda lbuf,x
        cmp #' '
        bne :+
        inx
        bne :-
:       cpx llen                ; the digits
        bcs @at
        lda lbuf,x
        jsr ndig
        bcs :+
        inx
        bne :-
:       cpx llen                ; one space
        bcs @at
        lda lbuf,x
        cmp #' '
        bne @at
        inx
@at:    stx cpos
@r:     rts

; load_line: the line at cur into lbuf, spelled out
load_line:
        lda cur
        sta p
        lda cur+1
        sta p+1
        jsr detok
        ldy #2
        lda (cur),y
        sta lnum
        iny
        lda (cur),y
        sta lnum+1
        ldx #0
:       cpx dlen
        bcs :+
        lda dbuf,x
        sta lbuf,x
        inx
        bne :-
:       stx llen
        lda #0
        sta ldirty
        lda cpos
        jmp clamp

; commit: the line in lbuf put back into the text (tokenized for BASIC);
; carry set when there is no room (then it stays in lbuf)
commit: lda ldirty
        bne :+
        clc
        rts
:       jsr crunch              ; tbuf, tlen, nnum
        lda cur
        sta s
        lda cur+1
        sta s+1
        jsr rec_size
        sta osize
        lda tlen
        clc
        adc #5
        sta nsize
        jsr replace
        bcc :+
        lda #M_MEM
        sta msg
        sec
        rts
:       ldy #2
        lda nnum
        sta (cur),y
        sta lnum
        iny
        lda nnum+1
        sta (cur),y
        sta lnum+1
        ldx #0
:       cpx tlen
        bcs :+
        iny
        lda tbuf,x
        sta (cur),y
        inx
        bne :-
:       iny
        lda #0
        sta (cur),y
        ldy #1                  ; (a link, for relink)
        lda #$FF
        sta (cur),y
        jsr relink
        lda #0
        sta ldirty
        lda #1
        sta dirty
        sta rflag               ; (its text may read differently now)
        clc
        rts

; go_next / go_prev: the cursor to the next / the previous line (the one
; it leaves put back); carry set when there is none
go_next:
        jsr commit
        bcs @r
        jsr next_addr
        ldy #1                  ; the end?
        lda (q),y
        bne :+
        sec
@r:     rts
:       lda q
        sta cur
        lda q+1
        sta cur+1
        jsr inc_idx
        jsr load_line
        clc
        rts

go_prev:
        lda cur
        cmp TXTTAB
        bne :+
        lda cur+1
        cmp TXTTAB+1
        bne :+
        sec
        rts
:       jsr commit
        bcs @r
        jsr find_prev
        lda p
        sta cur
        lda p+1
        sta cur+1
        jsr dec_idx
        jsr load_line
        clc
@r:     rts

inc_idx:
        inc idx
        bne :+
        inc idx+1
:       rts

dec_idx:
        lda idx
        bne :+
        dec idx+1
:       dec idx
        rts

; next_addr: q = the record after cur (its link)
next_addr:
        ldy #0
        lda (cur),y
        sta q
        iny
        lda (cur),y
        sta q+1
        rts

; find_prev: p = the record before cur (from the start)
find_prev:
        lda TXTTAB
        sta p
        lda TXTTAB+1
        sta p+1
@l:     ldy #0
        lda (p),y
        cmp cur
        bne :+
        iny
        lda (p),y
        cmp cur+1
        beq @r
:       ldy #0
        lda (p),y
        tax
        iny
        lda (p),y
        stx p
        sta p+1
        jmp @l
@r:     rts

; rec_size: A = the size of the record at s (link, number, text, $00)
rec_size:
        ldy #4
:       lda (s),y
        beq :+
        iny
        bne :-
:       iny
        tya
        rts

; replace: the record at s (osize bytes) becomes nsize bytes: the text
; after it moved, VARTAB with it; carry set when there is no room
replace:
        lda nsize
        sec
        sbc osize
        sta dl
        lda #0
        sbc #0
        sta dl+1                ; delta, signed
        lda VARTAB              ; the room
        clc
        adc dl
        sta w
        lda VARTAB+1
        adc dl+1
        sta w+1
        cmp #>TEXT_END
        bcc :+
        bne @no
        lda w
        cmp #<TEXT_END
        bcc :+
        beq :+
@no:    sec
        rts
:       lda s                   ; the tail: from s + osize to VARTAB
        clc
        adc osize
        sta p
        lda s+1
        adc #0
        sta p+1
        lda VARTAB
        sec
        sbc p
        sta mlen
        lda VARTAB+1
        sbc p+1
        sta mlen+1
        lda p                   ; to p + delta
        clc
        adc dl
        sta q
        lda p+1
        adc dl+1
        sta q+1
        lda dl+1
        bmi :+
        jsr move_up
        jmp @v
:       jsr move_down
@v:     lda w
        sta VARTAB
        lda w+1
        sta VARTAB+1
        clc
        rts

; move_down: mlen bytes from p to q, q below p
move_down:
        ldy #0
        ldx mlen+1
        beq @part
@page:  lda (p),y
        sta (q),y
        iny
        bne @page
        inc p+1
        inc q+1
        dex
        bne @page
@part:  ldx mlen
        beq @r
:       lda (p),y
        sta (q),y
        iny
        dex
        bne :-
@r:     rts

; move_up: mlen bytes from p to q, q above p: from the end
move_up:
        lda p+1
        clc
        adc mlen+1
        sta p+1
        lda q+1
        clc
        adc mlen+1
        sta q+1
        ldy mlen
        beq @pages
:       dey
        lda (p),y
        sta (q),y
        tya
        bne :-
@pages: ldx mlen+1
        beq @r
@page:  dec p+1
        dec q+1
        ldy #0
:       dey
        lda (p),y
        sta (q),y
        tya
        bne :-
        dex
        bne @page
@r:     rts

; relink: every line's link set from where its $00 is; ends at a link
; with $00 high (the end) or at VARTAB; a line without its $00 ends the
; text there
relink: lda TXTTAB
        sta p
        lda TXTTAB+1
        sta p+1
@l:     lda p                   ; p + 2 at VARTAB or after: the end
        clc
        adc #2
        tax
        lda p+1
        adc #0
        cmp VARTAB+1
        bcc :+
        bne @end
        cpx VARTAB
        bcs @end
:       ldy #1
        lda (p),y
        beq @end
        ldy #4
:       lda (p),y
        beq :+
        iny
        bne :-
        beq @end                ; (no $00: ends here)
:       iny
        tya
        clc
        adc p
        sta q
        lda p+1
        adc #0
        sta q+1
        ldy #0
        lda q
        sta (p),y
        iny
        lda q+1
        sta (p),y
        lda q
        sta p
        lda q+1
        sta p+1
        jmp @l
@end:   lda #0                  ; the end here
        tay
        sta (p),y
        iny
        sta (p),y
        lda p
        clc
        adc #2
        sta VARTAB
        lda p+1
        adc #0
        sta VARTAB+1
        rts

; new_text: an empty text
new_text:
        lda #0
        sta numd                ; (no numbers of its own)
        tay
        sta (TXTTAB),y
        iny
        sta (TXTTAB),y
        lda TXTTAB
        clc
        adc #2
        sta VARTAB
        lda TXTTAB+1
        adc #0
        sta VARTAB+1
        rts

; ensure_line: at least one line (an empty one, numbered 10 for BASIC)
ensure_line:
        ldy #1
        lda (TXTTAB),y
        bne @r
        lda TXTTAB
        sta s
        lda TXTTAB+1
        sta s+1
        lda #0
        sta osize
        lda #5
        sta nsize
        jsr replace
        ldy #0
        lda #$FF
        sta (TXTTAB),y
        iny
        sta (TXTTAB),y
        iny
        lda #0
        ldx mode
        beq :+
        lda #10
:       sta (TXTTAB),y
        iny
        lda #0
        sta (TXTTAB),y
        iny
        sta (TXTTAB),y
        jsr relink
@r:     rts

; ---------------------------------------------------------------------------
; Spelling out and tokenizing

; detok: the record at p spelled out into dbuf (dlen): for BASIC the
; number, a space, the text with its keywords; text as it is. Not inside
; quotes, after REM, or in DATA (up to a colon), as the tokenizer
detok:  ldx #0
        lda mode
        beq @text
        ldy #2
        lda (p),y
        pha
        iny
        lda (p),y
        tax
        pla
        jsr lnumtxt
        ldx #0
:       lda dig,x
        beq :+
        sta dbuf,x
        inx
        bne :-
:       lda #' '
        sta dbuf,x
        inx
@text:  lda #0
        sta inq
        sta raw
        sta data
        ldy #4
@l:     lda (p),y
        bne :+
        stx dlen
        rts
:       sta ch                  ; (most bytes: put as they are, whatever
        cmp #'"'                ; the state: only " : and tokens change it)
        beq @st
        cmp #':'
        beq @st
        cmp #$80
        bcs @st
        cpx #255
        bcs @n
        sta dbuf,x
        inx
        iny
        bne @l
        stx dlen
        rts
@st:    lda mode
        cmp #1
        bne @put
        lda inq
        ora raw
        beq :+
        lda ch                  ; in quotes, or after REM
        cmp #'"'
        bne @put
        lda raw
        bne @put
        lda #0
        sta inq
        beq @put
:       lda ch
        cmp #'"'
        bne :+
        lda #1
        sta inq
        bne @put
:       lda data
        beq :+
        lda ch
        cmp #':'
        bne @put
        lda #0
        sta data
        beq @put
:       lda ch
        cmp #$80
        bcc @put
        cmp #$CC
        bcs @put
        jsr keyword             ; a token: its keyword
        jmp @n
@put:   lda ch
        jsr dput
@n:     iny
        beq :+
        jmp @l
:       stx dlen
        rts

; dput: A to dbuf at X (at most 255)
dput:   cpx #255
        bcs :+
        sta dbuf,x
        inx
:       rts

; keyword: the keyword of token ch into dbuf at X (where it starts in
; RESLST: kw_off, made by kw_init)
keyword:
        sty ysave
        lda ch
        cmp #TOK_REM
        bne :+
        lda #1
        sta raw
:       cmp #TOK_DATA
        bne :+
        lda #1
        sta data
:       lda ch
        and #$7F
        tay
        lda kw_off,y
        tay
@copy:  lda RESLST,y
        pha
        and #$7F
        jsr dput
        iny
        pla
        bpl @copy
        ldy ysave
        rts

; kw_init: kw_off, where each keyword starts in RESLST (all 76 start in
; its first 256 bytes), so a token is spelled out without counting
kw_init:
        ldx #0
        ldy #0
@k:     tya
        sta kw_off,x
        inx
        cpx #NKW
        bcs @r
:       lda RESLST,y
        iny
        asl a
        bcc :-
        bcs @k
@r:     lda #$FF            ; kw_head: per first letter, its first
        ldx #127                ; keyword; kw_next: the next with the same
:       sta kw_head,x           ; letter ($FF: none), in RESLST's order
        dex
        bpl :-
        ldx #NKW-1
:       ldy kw_off,x
        lda RESLST,y
        and #$7F
        tay
        lda kw_head,y
        sta kw_next,x
        txa
        sta kw_head,y
        dex
        bpl :-
        rts

; crunch: lbuf into tbuf (tlen) and nnum: for BASIC the number first (none:
; the line's own), one space after it skipped, then the text tokenized as
; BASIC does (CRUNCH): keywords in RESLST's order, the first that matches;
; a shifted letter ends an abbreviation; ? is PRINT; nothing in quotes,
; after REM, in DATA up to a colon. Text: copied.
crunch: lda lnum
        sta nnum
        lda lnum+1
        sta nnum+1
        ldx #0
        ldy #0
        lda mode
        bne :+
        jmp @copy
:       stx inq                 ; the number
        stx raw
        stx data
:       cpx llen
        bcs @nn
        lda lbuf,x
        cmp #' '
        bne :+
        inx
        bne :-
:       jsr ndig
        bcc :+
@nn:    jmp @nonum
:       lda #0
        sta nnum
        sta nnum+1
        tay                     ; (hex: the digits, 4 at most)
@dig:   cpx llen
        bcs @num
        lda lbuf,x
        jsr ndig
        bcs @num
        sta tmp
        lda hexn
        beq @dec
        cpy #4
        bcs @num
        iny
        asl nnum                ; x 16
        rol nnum+1
        asl nnum
        rol nnum+1
        asl nnum
        rol nnum+1
        asl nnum
        rol nnum+1
        jmp @add
@dec:   lda nnum+1              ; above 6553: past 65535, 65535 it is
        cmp #>6554
        bcc :+
        bne @sat
        lda nnum
        cmp #<6554
        bcs @sat
:       jsr mul10
@add:   lda nnum
        clc
        adc tmp
        sta nnum
        bcc @nx
        inc nnum+1
        bne @nx
@sat:   lda #$FF
        sta nnum
        sta nnum+1
@nx:    inx
        bne @dig
@num:   ldy #0
        lda mode                ; BASIC: at most 63999
        cmp #1
        bne :+
        lda nnum+1
        cmp #>64000
        bcc :+
        lda #<63999
        sta nnum
        lda #>63999
        sta nnum+1
:       cpx llen
        bcs @body
        lda lbuf,x
        cmp #' '
        bne @body
        inx
        bne @body
@nonum: ldx #0
@body:  lda mode                ; LINES: the rest as typed
        cmp #2
        bne @tok
        ldy #0
        jmp @copy
@tok:   cpx llen
        bcc :+
        sty tlen
        rts
:       lda lbuf,x
        sta ch
        lda inq
        ora raw
        beq :+
        lda ch
        cmp #'"'
        bne @put
        lda raw
        bne @put
        lda #0
        sta inq
        beq @put
:       lda ch
        cmp #'"'
        bne :+
        lda #1
        sta inq
        bne @put
:       lda data
        beq :+
        lda ch
        cmp #':'
        bne @put
        lda #0
        sta data
        beq @put
:       lda ch
        cmp #'?'
        bne :+
        lda #TOK_PRINT
        sta ch
        bne @put
:       cmp #$80                ; graphics as they are
        bcs @put
        cmp #'0'                ; digits, : and ; as they are (as CRUNCH);
        bcc :+                  ; the operators (+ - * / ^ > = <) are
        cmp #'<'                ; tokens too
        bcc @put
:       jsr match               ; a keyword here?
        bcc @put
        lda tok
        sta ch
        cmp #TOK_REM
        bne :+
        lda #1
        sta raw
:       cmp #TOK_DATA
        bne :+
        lda #1
        sta data
:       ldx mend
        lda ch
        jsr tput
        jmp @tok
@put:   lda ch
        jsr tput
        inx
        jmp @tok
@copy:  cpx llen
        bcs :+
        lda lbuf,x
        jsr tput
        inx
        bne @copy
:       sty tlen
        rts

; tput: ch / A to tbuf at Y (at most MAXL)
tput:   cpy #MAXL
        bcs :+
        sta tbuf,y
        iny
:       rts

; match: a keyword at lbuf,x? carry set: tok, and mend (after it)
match:  sty ysave
        stx xsave
        lda lbuf,x              ; only the keywords with its first letter
        bmi @no                 ; (kw_head, kw_next) are compared
        tax
        lda kw_head,x
@k:     tax
        bpl @try
@no:    ldx xsave
        ldy ysave
        clc
        rts
@try:   stx mk
        lda kw_off,x
        clc
        adc #<RESLST
        sta r
        lda #>RESLST
        adc #0
        sta r+1
        ldy #0
        ldx xsave
@c:     cpx llen
        bcs @fail
        lda (r),y
        and #$7F
        cmp lbuf,x
        bne @abbr
        lda (r),y               ; the keyword's last letter: all of it
        bmi @yes
        iny
        inx
        bne @c
@abbr:  lda (r),y               ; a shifted letter: the abbreviation
        ora #$80
        cmp lbuf,x
        bne @fail
        cpy #0
        beq @fail
@yes:   inx
        stx mend
        lda mk
        ora #$80
        sta tok
        ldx xsave
        ldy ysave
        sec
        rts
@fail:  ldx mk
        lda kw_next,x
        jmp @k

; mul10: nnum = nnum * 10
mul10:  lda nnum
        sta w
        lda nnum+1
        sta w+1
        asl nnum
        rol nnum+1
        asl nnum
        rol nnum+1
        lda nnum
        clc
        adc w
        sta nnum
        lda nnum+1
        adc w+1
        sta nnum+1
        asl nnum
        rol nnum+1
        rts

; numtxt: the number A (low) X (high) in decimal into dig, $00 at the end
numtxt: sta w
        stx w+1
        ldy #0                  ; digits written
        ldx #0                  ; the power
@p:     lda #0
        sta tmp
@s:     lda w
        sec
        sbc pow_lo,x
        pha
        lda w+1
        sbc pow_hi,x
        bcc :+
        sta w+1
        pla
        sta w
        inc tmp
        bne @s
:       pla
        lda tmp
        bne :+
        cpy #0
        beq @skip
:       ora #'0'
        sta dig,y
        iny
@skip:  inx
        cpx #4
        bcc @p
        lda w
        ora #'0'
        sta dig,y
        iny
        lda #0
        sta dig,y
        rts

pow_lo: .byte <10000, <1000, <100, <10
pow_hi: .byte >10000, >1000, >100, >10

; lnumtxt: a line's number A (low) X (high) into dig as it is shown: in
; hex 4 digits, else decimal right-aligned in 5 (spaces before it)
lnumtxt:
        ldy hexn
        beq @dec
        ldy #0
        pha
        txa
        jsr hex2
        pla
        jsr hex2
        lda #0
        sta dig,y
        rts
@dec:   jsr numtxt              ; (Y: its length)
        ldx #5
:       lda dig,y               ; to the right, its $00 at 5
        sta dig,x
        dex
        dey
        bpl :-
        lda #' '
:       cpx #$80
        bcs :+
        sta dig,x
        dex
        bcc :-
:       rts

; hex2: A as two hex digits into dig at Y
hex2:   pha
        lsr a
        lsr a
        lsr a
        lsr a
        jsr @d
        pla
        and #$0F
@d:     cmp #10
        bcc :+
        adc #6
:       adc #'0'
        sta dig,y
        iny
        rts

; ndig: A a digit of a line number (with hexn 0-9 and A-F too)? carry
; clear and A its value, else carry set
ndig:   sec
        sbc #'0'
        cmp #10
        bcc @r
        pha
        lda hexn
        cmp #1
        pla
        bcc @no
        sbc #7
        cmp #10
        bcc @no
        cmp #16
@r:     rts
@no:    sec
        rts

; div40: A / TW (39): A = the quotient, X = the remainder: a column of a line
; as a row and a column on the screen. Without wrap a line is one row:
; A = 0, X = A (the column in the line; hoff not taken off)
div40:  ldx wrap
        bne :+
        tax
        lda #0
        rts
:       ldx #0
:       cmp tw
        bcc :+
        sbc tw
        inx
        bne :-
:       stx dtmp
        tax
        lda dtmp
        rts

; in_quotes: carry set when the cursor is inside quotes
in_quotes:
        ldx #0
        ldy #0
:       cpx cpos
        bcs :+
        lda lbuf,x
        cmp #'"'
        bne @n
        iny
@n:     inx
        bne :-
:       tya
        lsr a
        rts

; ---------------------------------------------------------------------------
; The screen

; draw: the text (all of it when rflag, else the cursor's line), the
; title, the status line, the cursor; the text scrolled until the cursor
; is on it
; ---------------------------------------------------------------------------
; The mouse (a 1351 in port 1: common/ports.inc)

; mouse_poll: the pointer moved; carry set on a left click (pressed now)
mouse_poll:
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
@still: lda mouse_on
        beq @no
        lda in_p1
        and #MB_LEFT
        tax
        eor mb_prev
        and #MB_LEFT
        stx mb_prev
        beq @held               ; no change
        txa
        beq @up                 ; let go
        lda #0
        sta mheld
        jsr mouse_cell
        sec
        rts
@held:  txa                     ; held on the scroll bar: each frame
        beq @no
        lda sb_mode
        beq @no
        sta mheld
        jsr mouse_cell
        sec
        rts
@up:    sta sb_mode             ; (0)
@no:    clc
        rts

; t_click: a click at mc_col, mc_row: the close box quits (as C= + Q); in
; the text, the cursor goes there. Each row down or up is one k_down or
; k_up (a row of a long line, or the next line), so the cursor moves row
; by row to the clicked one, then to the column.
t_click:
        lda in_opts
        beq :+
        jmp opt_click
:       lda mheld               ; held on the scroll bar
        beq :+
        jmp sb_hold
:       lda mc_row
        bne @text
        lda mc_col
        cmp #2
        bcs @r0
        jmp k_quit
@r0:
.ifdef FEEDBACK
        cmp #FB_COL             ; the @: feedback (common/feedback.inc)
        bne :+
        jmp fb_open
:
.endif
        rts
@text:  cmp #BROW
        bne @t2
        ldx mc_col              ; a button: its action, as its key
        lda btn_act,x
        beq @r
        asl a
        tax
        lda btn_jmp-1,x
        pha
        lda btn_jmp-2,x
        pha
        rts
@t2:    cmp #TROW+NROWS
        bcs @r
        lda mc_col              ; column 39: the scroll bar, if there is one
        cmp #SB_COL
        bcc :+
        lda sb_on
        beq @r
        jmp sb_press
:       lda crow
        bmi @r
        lda cpos                ; the cursor's row on the screen
        jsr div40
        clc
        adc crow
        sta mrow
@dn:    lda mrow
        cmp mc_row
        bcs @up
        inc mrow
        jsr k_down
        jmp @dn
@up:    lda mrow
        cmp mc_row
        beq @col
        dec mrow
        jsr k_up
        jmp @up
@col:   lda cpos                ; the row's start, plus the column
        jsr div40
        tax
        lda #0
:       dex
        bmi :+
        clc
        adc tw
        bne :-
:       ldx wrap
        bne :+
        clc
        adc hoff
:       clc
        adc mc_col
        bcs :+
        cmp llen
        bcc @set
:       lda llen
@set:   sta cpos
@r:     rts

; draw: what changed since the last draw: the cursor's line (typing,
; moving in it), the cursor moved to the line after or before (the old
; cursor put back, the screen scrolled when needed), else all of it
draw:   lda rflag               ; (all drawn: the scroll bar too)
        ora sbfull
        sta sbfull
        lda wrap                ; without wrap: hoff keeps the cursor on
        bne @go                 ; the screen (all redrawn when it moves)
        lda cpos
        cmp hoff
        bcs :+
        sbc #9                  ; (carry clear: cpos - 10)
        bcs @sh
        lda #0
        beq @sh
:       sbc hoff
        cmp tw
        bcc @go
        lda cpos
        sbc #29                 ; (carry set)
@sh:    sta hoff
        lda #1
        sta rflag
@go:    lda rflag
        bne @all
        lda idx
        cmp didx
        bne @mv
        lda idx+1
        cmp didx+1
        bne @mv
        lda llen                ; the line's rows changed: all of it
        jsr div40
        clc
        adc #1
        cmp lrows
        bne @all
        lda crow
        bmi @all
        sta row
        jsr draw_cur
        jmp @chk
@mv:    jsr moved
        bcc @chk
@all:   lda cur+1               ; the cursor above the top: it is the top
        cmp top+1
        bcc @top
        bne @a
        lda cur
        cmp top
        bcs @a
@top:   lda cur
        sta top
        lda cur+1
        sta top+1
@a:     jsr draw_all
        lda #$FF                ; the title and the buttons too
        sta tdirty
        jsr draw_buttons
@chk:   lda crow                ; the cursor not on the screen: one line
        bmi @down               ; further down
        lda cpos
        jsr div40
        clc
        adc crow
        cmp #TROW+NROWS
        bcc @ok
@down:  ldy #0
        lda (top),y
        tax
        iny
        lda (top),y
        stx top
        sta top+1
        jsr draw_all
        jmp @chk
@ok:    sta row                 ; the cursor: reversed
        lda cpos
        jsr div40
        txa
        ldx wrap
        bne :+
        sec
        sbc hoff
:       sta col
        ldy row
        lda row_lo,y
        clc
        adc col
        sta scr
        lda row_hi,y
        adc #0
        sta scr+1
        ldy #0
        lda (scr),y
        eor #$80
        sta (scr),y
        lda scr                 ; what the next draw starts from
        sta cscr
        lda scr+1
        sta cscr+1
        lda idx
        sta didx
        lda idx+1
        sta didx+1
        lda crow
        sta dcrow
        lda lrows
        sta dlrows
        lda dirty               ; the title when * comes or goes
        cmp tdirty
        beq :+
        sta tdirty
        jsr draw_title
:       jsr sb_update
        jmp draw_status

; ---------------------------------------------------------------------------
; The scroll bar (column 39, while the text is longer than the screen), as
; a desktop's: the arrows scroll a line, the track above or below the
; thumb a page, again and again while the button is held (the track's
; until the thumb reaches the pointer); the thumb is dragged. The thumb's
; size is the share of the lines on the screen, its place the top line's.
; The cursor stays where it is while it is on the screen, else it goes to
; the nearest line that is.

; sb_update: after a draw: the top line's number (sb_topi) and the lines
; (sb_lines) counted again when needed, the bar drawn when they changed
sb_update:
        lda sbfull
        bne @walk
        lda sbgeo
        beq :+
        jmp @geo
:       lda top
        cmp sb_top
        bne @chg
        lda top+1
        cmp sb_top+1
        bne @chg
        rts
@chg:   lda top                 ; the top the cursor's line: its number
        cmp cur
        bne :+
        lda top+1
        cmp cur+1
        bne :+
        lda idx
        sta sb_topi
        lda idx+1
        sta sb_topi+1
        jmp @geo
:       lda sb_top              ; the line after the last top: one more
        sta w
        lda sb_top+1
        sta w+1
        ldy #0
        lda (w),y
        cmp top
        bne @walk
        iny
        lda (w),y
        cmp top+1
        bne @walk
        inc sb_topi
        bne @geo
        inc sb_topi+1
        bne @geo
@walk:  lda #0                  ; from the start: the lines, the top's
        sta sbfull
        sta sb_lines
        sta sb_lines+1
        lda TXTTAB
        sta w
        lda TXTTAB+1
        sta w+1
@l:     lda w
        cmp top
        bne :+
        lda w+1
        cmp top+1
        bne :+
        lda sb_lines
        sta sb_topi
        lda sb_lines+1
        sta sb_topi+1
:       ldy #1
        lda (w),y               ; (the end: a link of 0)
        beq @geo
        inc sb_lines
        bne :+
        inc sb_lines+1
:       dey
        lda (w),y
        tax
        iny
        lda (w),y
        stx w
        sta w+1
        jmp @l
@geo:   lda #0
        sta sbgeo
        lda top
        sta sb_top
        lda top+1
        sta sb_top+1
        lda sb_lines            ; the highest top: the lines less a screen
        sec                     ; (at least where the top is)
        sbc #NROWS
        sta sb_max
        lda sb_lines+1
        sbc #0
        sta sb_max+1
        bcs :+
        lda #0
        sta sb_max
        sta sb_max+1
:       lda sb_max
        cmp sb_topi
        lda sb_max+1
        sbc sb_topi+1
        bcs :+
        lda sb_topi
        sta sb_max
        lda sb_topi+1
        sta sb_max+1
:       lda #40                 ; shown or not: the text's width (when it
        ldx sb_max              ; changes, all drawn again)
        bne :+
        ldx sb_max+1
        beq :++
:       lda #39
:       cmp tw
        beq :+
        sta tw
        jsr full
:       lda sb_max
        ora sb_max+1
        sta sb_on
        bne :+
        jmp sb_draw
:       lda #1                  ; the thumb's size: SB_TRACK x the share
        ldx sb_lines+1          ; of the lines on the screen
        bne @sz
        lda #<(SB_TRACK*NROWS)
        sta dv
        lda #>(SB_TRACK*NROWS)
        sta dv+1
        lda sb_lines
        jsr div16
        lda dv+1
        bne @big
        lda dv
        bne :+
        lda #1
:       cmp #SB_TRACK
        bcc @sz
@big:   lda #SB_TRACK-1
@sz:    sta sb_size
        lda #SB_TRACK
        sec
        sbc sb_size
        sta sb_room
        lda sb_topi             ; its place: sb_room x top / sb_max (both
        sta tq                  ; halved until sb_max is under 256)
        lda sb_topi+1
        sta tq+1
        lda sb_max
        sta tm
        lda sb_max+1
:       beq :+
        lsr a
        ror tm
        lsr tq+1
        ror tq
        tax
        txa
        jmp :-
:       lda tq
        ldx sb_room
        jsr mul8
        lda tm
        jsr div16
        lda dv
        cmp sb_room
        bcc :+
        lda sb_room
:       sta sb_pos
        ; (on to sb_draw)

; sb_draw: column 39 of the text rows: the bar, or the paper
sb_draw:
        ldx #0
@r:     txa
        clc
        adc #TROW
        tay
        lda row_lo,y
        sta w
        lda row_hi,y
        sta w+1
        lda sb_on
        bne :+
        lda #$A0                ; no bar: the paper
        ldy #COL_PAPER
        bne @put
:       lda #CH_UP
        cpx #0
        beq @bar
        lda #CH_DOWN
        cpx #NROWS-1
        beq @bar
        txa                     ; the track: the thumb where it is
        sec
        sbc #1
        sec
        sbc sb_pos
        cmp sb_size
        lda #CH_SB_TRACK
        bcs @bar
        lda #CH_SB_THUMB
@bar:   ldy #COL_BTN
@put:   sty tm
        ldy #SB_COL
        sta (w),y
        lda w+1
        clc
        adc #>(COLRAM-SCREEN)
        sta w+1
        lda tm
        sta (w),y
        inx
        cpx #NROWS
        bne @r
        rts

; div16: dv = dv / A, A = the remainder
div16:  sta dvd
        lda #0
        ldx #16
@l:     asl dv
        rol dv+1
        rol a
        bcs :+
        cmp dvd
        bcc @n
:       sbc dvd
        inc dv
@n:     dex
        bne @l
        rts

; mul8: dv = A x X (X small)
mul8:   sta mt
        lda #0
        sta dv
        sta dv+1
        cpx #0
        beq @r
:       lda dv
        clc
        adc mt
        sta dv
        bcc :+
        inc dv+1
:       dex
        bne :--
@r:     rts

; sb_press: the button down on the scroll bar (mc_row)
sb_press:
        lda #SB_DELAY
        sta sb_rep
        lda mc_row
        sec
        sbc #TROW
        tay
        bne :+
        lda #1                  ; the up arrow
        bne @go
:       cpy #NROWS-1
        bne :+
        lda #2                  ; the down arrow
        bne @go
:       dey                     ; the track: above the thumb, below, on
        tya
        sec
        sbc sb_pos
        bcs :+
        lda #3
        bne @go
:       cmp sb_size
        bcc :+
        lda #4
        bne @go
:       sta sb_grab
        lda #5
        sta sb_mode
        rts
@go:    sta sb_mode
        jmp sb_step

; sb_hold: each frame while the button is held after sb_press
sb_hold:
        lda sb_on
        beq @r
        lda sb_mode
        cmp #5
        bne :+
        jmp sb_drag
:       dec sb_rep
        bne @r
        lda #SB_REP
        sta sb_rep
        lda sb_mode             ; the track: until the thumb is there
        cmp #3
        bcc sb_step
        lda mc_row
        sec
        sbc #TROW+1
        bcc @r
        cmp #SB_TRACK
        bcs @r
        sec
        sbc sb_pos
        ldx sb_mode
        cpx #4
        beq :+
        bcs @r                  ; (3: the pointer above the thumb)
        bcc sb_step
:       bcc @r                  ; (4: below it)
        cmp sb_size
        bcs sb_step
@r:     rts

; sb_step: a step of sb_mode from the top: 1 a line up, 2 down, 3 a page
; up, 4 down (as far as there is)
sb_step:
        ldx sb_mode
        lda st_lo-1,x
        clc
        adc sb_topi
        sta tgt
        lda st_hi-1,x
        adc sb_topi+1
        sta tgt+1
        bpl :+                  ; (texts have fewer than 32768 lines)
        lda #0
        sta tgt
        sta tgt+1
:       lda sb_max
        cmp tgt
        lda sb_max+1
        sbc tgt+1
        bcc :+
        jmp sb_goto
:       lda sb_max
        sta tgt
        lda sb_max+1
        sta tgt+1
        jmp sb_goto
st_lo:  .byte <-1, <1, <(1-NROWS), <(NROWS-1)
st_hi:  .byte >-1, >1, >(1-NROWS), >(NROWS-1)

; sb_drag: the thumb follows the pointer (as far as it goes), the top
; line with it: the cell x sb_max / sb_room, the nearest
sb_drag:
        lda mc_row
        sec
        sbc #TROW+1
        bcs :+
        lda #0
:       sec
        sbc sb_grab
        bcs :+
        lda #0
:       cmp sb_room
        bcc :+
        lda sb_room
:       sta tc
        lda sb_max              ; q, r = sb_max / sb_room
        sta dv
        lda sb_max+1
        sta dv+1
        lda sb_room
        jsr div16
        sta tr
        lda dv                  ; tgt = cell x q
        sta tq
        lda dv+1
        sta tq+1
        lda #0
        sta tgt
        sta tgt+1
        ldx tc
        beq @f
:       lda tgt
        clc
        adc tq
        sta tgt
        lda tgt+1
        adc tq+1
        sta tgt+1
        dex
        bne :-
@f:     lda tr                  ; + (cell x r + sb_room / 2) / sb_room
        ldx tc
        jsr mul8
        lda sb_room
        lsr a
        clc
        adc dv
        sta dv
        bcc :+
        inc dv+1
:       lda sb_room
        jsr div16
        lda dv
        clc
        adc tgt
        sta tgt
        bcc :+
        inc tgt+1
:       lda tgt
        cmp sb_topi
        bne sb_goto
        lda tgt+1
        cmp sb_topi+1
        bne sb_goto
        rts

; sb_goto: line tgt at the top; the cursor kept if it is still on the
; screen, else on the nearest line that is
sb_goto:
        jsr commit
        bcc :+
        rts
:       lda TXTTAB
        sta w
        lda TXTTAB+1
        sta w+1
        lda tgt
        sta tq
        lda tgt+1
        sta tq+1
@w:     lda tq
        ora tq+1
        beq @top
        ldy #0
        lda (w),y
        tax
        iny
        lda (w),y
        stx w
        sta w+1
        lda tq
        bne :+
        dec tq+1
:       dec tq
        jmp @w
@top:   lda w
        sta top
        sta sb_top
        lda w+1
        sta top+1
        sta sb_top+1
        lda tgt
        sta sb_topi
        lda tgt+1
        sta sb_topi+1
        lda #1
        sta sbgeo
        lda idx                 ; the cursor above the top: the top line
        cmp tgt
        lda idx+1
        sbc tgt+1
        bcs @below
        lda top
        sta cur
        lda top+1
        sta cur+1
        lda tgt
        sta idx
        lda tgt+1
        sta idx+1
        jmp @load
@below: lda #0                  ; from the top, the rows of each line
        sta tc
@ln:    lda w
        sta p
        lda w+1
        sta p+1
        jsr detok
        lda dlen
        jsr div40
        sec                     ; (rows - 1, +1)
        adc tc
        cmp #NROWS+1
        bcs @over
        sta tc
        lda tgt                 ; the cursor's line: on the screen
        cmp idx
        bne :+
        lda tgt+1
        cmp idx+1
        beq @load
:       ldy #1
        lda (w),y               ; (the end)
        beq @load
        lda w
        sta tq
        lda w+1
        sta tq+1
        dey
        lda (w),y
        tax
        iny
        lda (w),y
        stx w
        sta w+1
        inc tgt
        bne @ln
        inc tgt+1
        bne @ln
@over:  lda w                   ; the cursor below the screen: the last
        cmp top                 ; line on it (the top, if that one alone
        bne :+                  ; is longer than the screen)
        lda w+1
        cmp top+1
        beq @set
:       lda tq
        sta w
        lda tq+1
        sta w+1
        lda tgt
        bne :+
        dec tgt+1
:       dec tgt
@set:   lda w
        sta cur
        lda w+1
        sta cur+1
        lda tgt
        sta idx
        lda tgt+1
        sta idx+1
@load:  jsr load_line
        jmp full

; moved: the cursor went to the next or the previous line (idx one more
; or less than didx), nothing else changed: the old cursor put back, the
; new line drawn where it is, the screen scrolled to show it. Carry set
; when it is not that simple (then all is drawn)
moved:  lda cscr                  ; the old cursor: reversed as the rest
        sta scr
        lda cscr+1
        sta scr+1
        ldy #0
        lda (scr),y
        eor #$80
        sta (scr),y
        lda llen                ; nr: the new line's rows
        jsr div40
        clc
        adc #1
        sta nr
        cmp #NROWS+1
        bcc :+
        rts                     ; (carry set)
:       lda didx                ; idx - didx
        clc
        adc #1
        tax
        lda didx+1
        adc #0
        cpx idx
        bne @prev
        cmp idx+1
        bne @prev
        lda dcrow               ; the next line: below the old one
        clc
        adc dlrows
        sta row
        lda #0
        sta nscr
@fit:   lda row                 ; scrolled up a line at a time until it fits
        clc
        adc nr
        cmp #TROW+NROWS+1
        bcc @nx
        lda top
        sta p
        lda top+1
        sta p+1
        jsr detok
        lda dlen
        jsr div40
        clc
        adc #1
        pha
        jsr scroll_up
        pla
        sta tmp
        lda row
        sec
        sbc tmp
        sta row
        ldy #0
        lda (top),y
        tax
        iny
        lda (top),y
        stx top
        sta top+1
        inc nscr
        jmp @fit
@nx:    lda nscr                ; not scrolled: the line alone
        bne :+
        jsr draw_cur
        clc
        rts
:       lda cur                 ; scrolled: it and what follows, to the bottom
        sta s
        lda cur+1
        sta s+1
        jsr draw_from
        clc
        rts
@prev:  lda didx                ; idx = didx - 1?
        sec
        sbc #1
        tax
        lda didx+1
        sbc #0
        cpx idx
        bne @no
        cmp idx+1
        bne @no
        lda dcrow
        sec
        sbc nr
        bcc @up
        cmp #TROW
        bcc @up
        sta row                 ; above the old one, on the screen
        jsr draw_cur
        clc
        rts
@up:    lda dcrow               ; the old line the top: all down nr rows
        cmp #TROW
        bne @no
        lda cur
        sta top
        lda cur+1
        sta top+1
        lda nr
        jsr scroll_down
        lda #TROW
        sta row
        jsr draw_cur
        clc
        rts
@no:    sec
        rts

; scroll_up: the text rows up A rows (the rows left at the bottom: as they
; were)
scroll_up:
        sta tmp
        ldx #TROW
@r:     txa
        clc
        adc tmp
        cmp #TROW+NROWS
        bcs @d
        tay
        jsr copy_row
        inx
        bne @r
@d:     rts

; scroll_down: the text rows down A rows
scroll_down:
        sta tmp
        ldx #TROW+NROWS-1
@r:     txa
        sec
        sbc tmp
        bcc @d
        cmp #TROW
        bcc @d
        tay
        jsr copy_row
        dex
        bne @r
@d:     rts

; copy_row: screen row Y to row X (X, Y kept)
copy_row:
        lda row_lo,y
        sta scr
        lda row_hi,y
        sta scr+1
        lda row_lo,x
        sta w
        lda row_hi,x
        sta w+1
        sty ysave
        ldy tw                  ; (not the scroll bar)
        dey
:       lda (scr),y
        sta (w),y
        dey
        bpl :-
        ldy ysave
        rts

; draw_all: every text row from top
draw_all:
        lda #0
        sta rflag
        lda #$FF
        sta crow
        lda #TROW
        sta row
        lda top
        sta s
        lda top+1
        sta s+1
; draw_from: the lines from s, from row on
draw_from:
@l:     lda row
        cmp #TROW+NROWS
        bcs @r
        ldy #1                  ; the end: the rest empty
        lda (s),y
        beq @rest
        lda s
        cmp cur
        bne @other
        lda s+1
        cmp cur+1
        bne @other
        jsr draw_cur
        jmp @n
@other: lda s
        sta p
        lda s+1
        sta p+1
        jsr detok
        lda #<dbuf
        sta w
        lda #>dbuf
        sta w+1
        lda dlen
        sta wlen
        jsr draw_rows
@n:     ldy #0
        lda (s),y
        tax
        iny
        lda (s),y
        stx s
        sta s+1
        jmp @l
@rest:  lda #0
        sta wlen
:       lda row
        cmp #TROW+NROWS
        bcs @r
        jsr draw_rows
        jmp :-
@r:     rts

; draw_cur: the cursor's line (lbuf) from row
draw_cur:
        lda row
        sta crow
        lda #<lbuf
        sta w
        lda #>lbuf
        sta w+1
        lda llen
        sta wlen
        jsr div40
        clc
        adc #1
        sta lrows
        jmp draw_rows

; draw_rows: wlen characters at w, 40 a row from row (wlen / 40 + 1 rows,
; up to the last text row); row after them
draw_rows:
        lda #0                  ; without wrap: one row, from hoff
        ldx wrap
        bne :+
        lda hoff
:       sta off
@row:   lda row
        cmp #TROW+NROWS
        bcs @r
        tax
        lda row_lo,x
        sta scr
        lda row_hi,x
        sta scr+1
        ldy #0
@c:     tya
        clc
        adc off
        bcs @sp
        cmp wlen
        bcs @sp
        sty ysave
        tay
        lda (w),y
        jsr p2s
        ldy ysave
        bcc :+
@sp:    lda #' '
:       eor #$80                ; reversed: black on the paper
        sta (scr),y
        iny
        cpy tw
        bcc @c
        lda #COL_PAPER
        sta rcol
        jsr color_text
        inc row
        lda wrap
        beq @r
        lda off
        clc
        adc tw
        bcs @r
        sta off
        cmp wlen
        bcc @row
        beq @row
@r:     rts

; color_row: the row at scr in the colour rcol (color_text: its text,
; not the scroll bar)
color_text:
        ldy tw
        .byte $2C               ; (BIT: skips the next)
color_row:
        ldy #40
        dey
        lda scr+1
        pha
        clc
        adc #>(COLRAM-SCREEN)
        sta scr+1
        lda rcol
:       sta (scr),y
        dey
        bpl :-
        pla
        sta scr+1
        rts

; p2s: PETSCII A as a screen code (control codes reversed, as the C64
; shows them in quotes); carry clear
p2s:    cmp #$20
        bcc @rev
        cmp #$40
        bcc @r
        cmp #$60
        bcc @m40
        cmp #$80
        bcc @m20
        cmp #$A0
        bcc @c80
        cmp #$C0
        bcc @m40
        cmp #$FF
        beq @pi
        sec
        sbc #$80                ; $C0-$FE
        clc
        rts
@rev:   ora #$80
@r:     clc
        rts
@m40:   sec
        sbc #$40
        clc
        rts
@m20:   sec
        sbc #$20
        clc
        rts
@c80:   adc #$40                ; (carry clear)
        clc
        rts
@pi:    lda #$5E
        clc
        rts

; draw_buttons: the button bar, as Minibench's: light grey buttons, the
; keys in light blue
draw_buttons:
        ldx #BROW
        jsr row_at
        lda scr+1
        clc
        adc #>(COLRAM-SCREEN)
        sta w+1
        lda scr
        sta w
        ldy #39
:       lda btn_txt,y
        jsr p2s
        eor #$80
        sta (scr),y
        lda btn_col,y
        sta (w),y
        dey
        bpl :-
        rts

; the button bar (BROW): its text (PETSCII), colours and actions:
; " NEW OPEN SAVE F1 OPTIONS  UP  DOWN QUIT"
btn_txt:
        .byte $20, $CE, $C5, $D7, $20, $CF, $D0, $C5, $CE, $20
        .byte $D3, $C1, $D6, $C5, $20, $C6, $31, $20, $CF, $D0
        .byte $D4, $C9, $CF, $CE, $D3, $20, $20, $D5, $D0, $20
        .byte $20, $C4, $CF, $D7, $CE, $20, $D1, $D5, $C9, $D4
btn_col:
        .byte COL_PAPER, COL_KEY, COL_BTN, COL_BTN, COL_PAPER, COL_KEY, COL_BTN, COL_BTN
        .byte COL_BTN, COL_PAPER, COL_KEY, COL_BTN, COL_BTN, COL_BTN, COL_PAPER, COL_KEY
        .byte COL_KEY, COL_BTN, COL_BTN, COL_BTN, COL_BTN, COL_BTN, COL_BTN, COL_BTN
        .byte COL_BTN, COL_PAPER, COL_PAPER, COL_BTN, COL_BTN, COL_PAPER, COL_PAPER, COL_BTN
        .byte COL_BTN, COL_BTN, COL_BTN, COL_PAPER, COL_KEY, COL_BTN, COL_BTN, COL_BTN
btn_act:
        .byte 0, 1, 1, 1, 0, 2, 2, 2, 2, 0
        .byte 3, 3, 3, 3, 0, 4, 4, 4, 4, 4
        .byte 4, 4, 4, 4, 4, 0, 0, 5, 5, 0
        .byte 0, 6, 6, 6, 6, 0, 7, 7, 7, 7
btn_jmp: .word k_new-1, k_open-1, k_save-1, k_opts-1, k_pgup-1, k_pgdn-1, k_quit-1

; draw_title: the title bar (row 0), as Minibench's: the close box, the
; name, * when unsaved, stripes to the end
draw_title:
        ldx #0
        jsr row_at
        lda #2                  ; the close box: columns 0-1
        sta scol
        lda #<txt_title
        ldx #>txt_title
        jsr sput
        lda flen
        bne :+
        lda #<txt_noname
        ldx #>txt_noname
        jsr sput
        jmp @d
:       ldx #0
:       cpx flen
        bcs @d
        lda fname,x
        jsr cput
        inx
        bne :-
@d:     lda dirty
        beq :+
        lda #' '
        jsr cput
        lda #'*'
        jsr cput
:       lda #' '                ; as Minibench's title bar: a space, then
        jsr cput                ; stripes (=) to the end
        ldy scol
        lda #'='+$80
:       cpy #40
        bcs :+
        sta (scr),y
        iny
        bne :-
:       lda #COL_TITLE_ROM      ; the title bar's colour (theme.inc:
        sta rcol                ;  COL_TITLE, light blue; dark: grey),
        jsr color_row           ;  as the other ROM-font programs'
        lda #'*'+$80            ; the close box: an asterisk, then a space
        sta SCREEN              ; (reversed, as the rest of the title)
        lda #COL_CLOSE          ; its own colour
        sta COLRAM
        lda #$A0
        sta SCREEN+1
.ifdef FEEDBACK
        jmp fb_icon             ; the @ in the title bar's corner
.else
        rts
.endif

; draw_status: row 24, reversed: the message, or the line, the column,
; BASIC or TEXT, the bytes free
draw_status:
        ldx #SROW
        jsr row_at
        lda #COL_EDIT
        sta rcol
        lda msg
        beq @info
        asl a
        tax
        lda msgs-2+1,x
        pha
        lda msgs-2,x
        tax
        pla
        jsr sput_ax
        jmp pad_rev
@info:  lda #COL_PAPER
        sta rcol
        lda #<txt_line
        ldx #>txt_line
        jsr sput
        lda idx
        clc
        adc #1
        pha
        lda idx+1
        adc #0
        tax
        pla
        jsr nput
        lda #<txt_col
        ldx #>txt_col
        jsr sput
        lda cpos
        clc
        adc #1
        ldx #0
        jsr nput
        ldy mode
        lda mtxt_lo,y
        ldx mtxt_hi,y
        jsr sput
        lda #' '
        jsr cput
        lda #<TEXT_END
        sec
        sbc VARTAB
        pha
        lda #>TEXT_END
        sbc VARTAB+1
        tax
        pla
        jsr nput
        lda #<txt_free
        ldx #>txt_free
        jsr sput
        jmp pad_rev

; status_txt: the text A/X on the status line (now)
status_txt:
        pha
        txa
        pha
        ldx #SROW
        jsr row_at
        lda #COL_EDIT
        sta rcol
        pla
        tax
        pla
        jsr sput
        jmp pad_rev

; row_at: output (cput) from row X's start
row_at: lda row_lo,x
        sta scr
        lda row_hi,x
        sta scr+1
        lda #0
        sta scol
        rts

; cput: PETSCII A at scol, reversed
cput:   stx xsave
        ldy scol
        cpy #40
        bcs :+
        jsr p2s
        eor #$80
        sta (scr),y
        inc scol
:       ldx xsave
        rts

; sput: the text at A (low) X (high), $00 at the end; sput_ax the same
sput:   sta r
        stx r+1
        jmp :+
sput_ax:
        sta r+1
        stx r
:       ldy #0
:       lda (r),y
        beq :+
        cmp #'A'                ; the editor's words (and the drive's) in
        bcc @c                  ; capitals, in the lower and upper case
        cmp #'Z'+1              ; set too: A-Z as SHIFT + A-Z
        bcs @c
        ora #$80
@c:     sty ysave
        jsr cput
        ldy ysave
        iny
        bne :-
:       rts

; nput: the number A (low) X (high)
nput:   jsr numtxt
        ldx #0
:       lda dig,x
        beq :+
        jsr cput
        inx
        bne :-
:       rts

; pad_rev: reversed spaces to the row's end, then the row's colour
pad_rev:
:       lda scol
        cmp #40
        bcs :+
        lda #' '
        jsr cput
        jmp :-
:       jmp color_row

; ---------------------------------------------------------------------------
; Names and files

; ask_name: the name on the status line after the prompt A/X, the current
; one there to change, as on the C64's screen (common/lineed.inc: CRSR
; left/right, HOME, SHIFT+CLR, DEL, INST, typing over; the cursor a
; reversed cell); RETURN takes it (carry clear), RUN/STOP cancels
ask_name:
        sta q
        stx q+1
        lda #0                  ; the name, with its type, to edit
        jsr open_name
        lda #NAME_MAX
        sta le_max
        lda #<nbuf
        ldy #>nbuf
        jsr le_init
@show:  ldx #SROW
        jsr row_at
        lda q
        ldx q+1
        jsr sput
        lda scol                ; (where the name starts)
        pha
        ldx #0
:       cpx nlen
        bcs :+
        lda nbuf,x
        jsr cput
        inx
        bne :-
:       jsr pad_rev
        pla                     ; the cursor: its cell reversed back
        clc
        adc le_pos
        tay
        cpy #40
        bcs :+
        lda (scr),y
        eor #$80
        sta (scr),y
:       jsr getkey
        cmp #KEY_RET
        beq @ok
        cmp #KEY_STOP
        beq @no
        jsr le_key              ; CRSR, HOME, CLR, DEL, INST
        bcc @show
        cmp #$20
        bcc @show
        cmp #$80
        bcc :+
        cmp #$A0
        bcc @show
:       jsr le_type
        jmp @show
@ok:    lda nlen
        beq @no
        ldx #0
:       lda nbuf,x
        sta fname,x
        inx
        cpx nlen
        bcc :-
        stx flen
        lda #0
        sta ftype
        jsr split_type
        clc
        rts
@no:    sec
        rts

NAME_MAX = 40

; split_type: a name ending in ,P ,S or ,U: the type taken off it
split_type:
        ldx flen
        cpx #3
        bcc @r
        lda fname-2,x
        cmp #','
        bne @r
        lda fname-1,x
        cmp #'P'
        beq :+
        cmp #'S'
        beq :+
        cmp #'U'
        bne @r
:       sta ftype
        dex
        dex
        stx flen
@r:     rts

; parse_args: the command line from a shell (docs/SHELL.md, Arguments):
; a name (in quotes if it has spaces), its type (,P ,S ,U), /Dn the drive
parse_args:
        lda BUF                 ; run from BASIC: none
        bpl :+
        rts
:       ldy COUNT
        jsr @sp
        lda BUF,y
        bne :+
        rts
:
        ldx #0
        cmp #'"'
        bne @plain
        iny
:       lda BUF,y               ; "NAME"
        beq @got
        iny
        cmp #'"'
        beq @got
        jsr @add
        jmp :-
@plain: lda BUF,y               ; NAME up to a space
        beq @got
        cmp #' '
        beq @got
        jsr @add
        iny
        bne @plain
@got:   stx flen
        lda BUF,y               ; ,T after the quotes
        cmp #','
        bne :+
        lda BUF+1,y
        sta ftype
        iny
        iny
:       jsr split_type
@opt:   jsr @sp                 ; options
        lda BUF,y
        cmp #'/'
        bne @r
        lda BUF+1,y
        iny
        iny
        cmp #'D'
        bne @opt
        lda #0                  ; /Dn: the drive
        sta tmp
:       lda BUF,y
        sec
        sbc #'0'
        cmp #10
        bcs :+
        sta tmp+1
        lda tmp
        asl a
        asl a
        adc tmp
        asl a
        adc tmp+1
        sta tmp
        iny
        bne :-
:       lda tmp
        cmp #8
        bcc @opt
        cmp #31
        bcs @opt
        sta dev
        jmp @opt
@r:     rts
@sp:    lda BUF,y
        cmp #' '
        bne :+
        iny
        bne @sp
:       rts
@add:   cpx #NAME_MAX
        bcs :+
        sta fname,x
        inx
:       rts

; open_name: nbuf = the name, its type and ,A (A: R or W); nlen
open_name:
        pha
        ldx #0
        jsr place
        lda ftype
        beq :+
        lda #','
        sta nbuf,x
        inx
        lda ftype
        sta nbuf,x
        inx
:       pla
        beq :+
        tay
        lda #','
        sta nbuf,x
        inx
        tya
        sta nbuf,x
        inx
:       stx nlen
        rts

; hget: a byte of the file's start into hb (hn of them), none after the end
hget:   lda eof
        bne :+
        jsr fget
        ldx hn
        sta hb,x
        inc hn
:       rts

; set_mode: the mode nmode (TEXT, LINES numbered as typed, BASIC
; tokenized), the whole text converted (the line in lbuf put back first)
set_mode:
        ldx mode
        lda meff,x              ; text converts as lines, numbered first
        sta eold
        ldx nmode
        lda meff,x
        sta enew
        lda mode
        bne :++
        jsr own_nums            ; TEXT whose every line starts with a
        bcc :+                  ;  number (typed BASIC): those numbers
        jsr renum
        jmp :++
:       lda #0                  ; (spelled out as text: crunch takes the
        sta eold                ;  number from the line itself)
:       lda mode                ; to TEXT from numbered lines: their numbers
        beq :+                  ; kept (renum keeps them)
        lda nmode
        bne :+
        lda #1
        sta numd
:       lda eold
        cmp enew
        bne :+
        jmp @set
:       cmp #1                  ; from BASIC the text grows: room for it?
        bne @go
        jsr room
        bcc @go
        lda #M_MEM
        sta msg
        rts
; the text moved to the top (its end at TEXT_END), then each line
; converted once, down into place from TXTTAB: one pass (a line at a time
; put back with commit moved all that follows it, and relinked)
@go:    lda VARTAB              ; mlen: the text and its end
        sec
        sbc TXTTAB
        sta mlen
        lda VARTAB+1
        sbc TXTTAB+1
        sta mlen+1
        lda #<TEXT_END
        sec
        sbc mlen
        sta q
        sta s                   ; s: the line read
        lda #>TEXT_END
        sbc mlen+1
        sta q+1
        sta s+1
        lda TXTTAB
        sta p
        sta cur                 ; cur: where it goes
        lda TXTTAB+1
        sta p+1
        sta cur+1
        jsr move_up
@l:     ldy #1
        lda (s),y
        bne :+
        jmp @end
:       jsr rec_size
        sta osize
        lda s
        sta p
        lda s+1
        sta p+1
        lda eold                ; spelled out as it was
        sta mode
        jsr detok
        ldy #2
        lda (s),y
        sta lnum
        iny
        lda (s),y
        sta lnum+1
        ldx #0
:       cpx dlen
        bcs :+
        lda dbuf,x
        sta lbuf,x
        inx
        bne :-
:       stx llen
        lda enew                ; and put back as it will be
        sta mode
        jsr crunch              ; tbuf, tlen, nnum
        lda s                   ; the next line read
        clc
        adc osize
        sta s
        bcc :+
        inc s+1
:       lda tlen                ; w: after this one, at most s
        clc
        adc #5
        adc cur
        sta w
        lda cur+1
        adc #0
        sta w+1
        cmp s+1
        bcc @put
        bne @full
        lda s
        cmp w
        bcs @put
@full:  lda s                   ; (cannot be, room said so) the rest as
        sec                     ; it is, after what is converted
        sbc osize
        sta p
        lda s+1
        sbc #0
        sta p+1
        lda #<TEXT_END
        sec
        sbc p
        sta mlen
        lda #>TEXT_END
        sbc p+1
        sta mlen+1
        lda cur
        sta q
        clc
        adc mlen
        sta VARTAB
        lda cur+1
        sta q+1
        adc mlen+1
        sta VARTAB+1
        jsr move_down
        jsr relink
        lda #M_MEM
        sta msg
        bne @set
@put:   ldy #0                  ; link, number, text, $00
        lda w
        sta (cur),y
        iny
        lda w+1
        sta (cur),y
        iny
        lda nnum
        sta (cur),y
        iny
        lda nnum+1
        sta (cur),y
        ldx #0
:       cpx tlen
        bcs :+
        iny
        lda tbuf,x
        sta (cur),y
        inx
        bne :-
:       iny
        lda #0
        sta (cur),y
        lda w
        sta cur
        lda w+1
        sta cur+1
        jmp @l
@end:   lda #0                  ; the end
        tay
        sta (cur),y
        iny
        sta (cur),y
        lda cur
        clc
        adc #2
        sta VARTAB
        lda cur+1
        adc #0
        sta VARTAB+1
@set:   lda nmode
        sta mode
        lda #1
        sta dirty
        jmp text_home

meff:   .byte 2, 1, 2

; own_nums: in TEXT, does every line start with a number (spaces, then a
; digit)? carry clear: yes (and at least one line); else carry set (0.34:
; "10 REM" typed as text became "20 10 REM" in BASIC)
own_nums:
        lda TXTTAB
        sta p
        lda TXTTAB+1
        sta p+1
        ldy #1
        lda (p),y
        beq @no
@l:     ldy #1                  ; the end?
        lda (p),y
        bne :+
        clc
        rts
:       ldy #4                  ; the text: spaces, then a digit
:       lda (p),y
        cmp #' '
        bne :+
        iny
        bne :-
:       sec
        sbc #'0'
        cmp #10
        bcs @no
        ldy #0                  ; the next line
        lda (p),y
        tax
        iny
        lda (p),y
        sta p+1
        stx p
        jmp @l
@no:    sec
        rts

; k_opts (F1, the OPTIONS button): the options page over the text: the
; mode (T, L, B: the whole text converted at once) and line wrap (W), by
; key or click; RETURN, F1, RUN/STOP or a click elsewhere go back
k_opts: jsr commit
        bcc :+
        rts
:       lda #1
        sta in_opts
@draw:  jsr draw_opts
@key:   lda #0
        sta okey
        lda #1
        sta want_click
        jsr getkey
        ldx #0
        stx want_click
        stx msg
        tax
        bne :+
        lda okey
        beq @key
:       ldx #0                  ; T, B, L: the mode
:       cmp okeys,x
        beq @mode
        inx
        cpx #3
        bcc :-
        cmp #'W'
        bne :+
        lda wrap
        eor #1
        sta wrap
        lda #0
        sta hoff
        beq @draw
:       cmp #'H'
        bne :+
        lda hexn
        eor #1
        sta hexn
        jmp @draw
:       cmp #KEY_RET
        beq @back
        cmp #KEY_F1
        beq @back
        cmp #KEY_STOP
        bne @key
@back:  lda #0
        sta in_opts
        jsr load_line           ; (its number as now shown)
        jmp full
@mode:  cpx mode
        beq @key
        stx nmode
        lda #<txt_conv
        ldx #>txt_conv
        jsr status_txt
        jsr set_mode
        jmp @draw

okeys:  .byte 'T', 'B', 'L'     ; by mode: TEXT, BASIC, LINES
orow:   .byte 4, 6, 5           ; its row on the page

; opt_click: a click on the options page: on an option its key, the close
; box RUN/STOP, elsewhere RETURN (back)
opt_click:
        ldx #KEY_RET
        lda mc_row
        bne :+
        lda mc_col
        cmp #2
        bcs @k
        ldx #KEY_STOP
        bne @k
:       cmp #8
        bne :+
        ldx #'W'
        bne @k
:       cmp #9
        bne :+
        ldx #'H'
        bne @k
:       ldy #2
:       cmp orow,y
        bne :+
        ldx okeys,y
        bne @k
:       dey
        bpl :--
@k:     stx okey
        rts

; draw_opts: the options page: the text rows cleared, the lines of opt_txt
; (row, column, text), the marks of what is on (lit), the keys
draw_opts:
        lda #TROW
        sta row
        lda #0
        sta wlen
:       jsr draw_rows
        lda row
        cmp #TROW+NROWS
        bcc :-
        ldx #0
@l:     lda opt_txt,x
        bmi @marks
        stx lx
        tax
        jsr row_at
        ldx lx
        lda opt_txt+1,x
        sta scol
        txa
        clc
        adc #<(opt_txt+2)
        pha
        lda #0
        adc #>(opt_txt+2)
        tax
        pla
        jsr sput
        ldx lx                  ; the next: after the $00
:       inx
        lda opt_txt+1,x
        bne :-
        inx
        inx
        bne @l
@marks: ldy mode                ; the mode's ( ) and wrap's [ ]: * and lit
        ldx orow,y
        jsr opt_mark
        lda wrap
        beq :+
        ldx #8
        jsr opt_mark
:       lda hexn
        beq :+
        ldx #9
        jsr opt_mark
:       ldx #2                  ; the keys
:       lda orow,x
        tay
        lda #12
        jsr key_col
        dex
        bpl :-
        ldy #8
        lda #12
        jsr key_col
        iny
        lda #12
        jsr key_col
        lda msg
        bne :+
        lda #<txt_optst
        ldx #>txt_optst
        jmp status_txt
:       jmp draw_status

; opt_mark: * in the ( ) or [ ] on row X (columns 8-10), lit
opt_mark:
        jsr row_at
        lda #9
        sta scol
        lda #'*'
        jsr cput
        lda scr+1
        clc
        adc #>(COLRAM-SCREEN)
        sta scr+1
        lda #COL_ON
        ldy #10
:       sta (scr),y
        dey
        cpy #8
        bcs :-
        rts

; key_col: the cell at row Y, column A in the key colour (X kept)
key_col:
        clc
        adc row_lo,y
        sta scr
        lda row_hi,y
        adc #>(COLRAM-SCREEN)
        sta scr+1
        tya
        pha
        ldy #0
        lda #COL_KEY
        sta (scr),y
        pla
        tay
        rts

; the options page: row, column, text ($00); $FF at the end
opt_txt:
        .byte 2, 1, "OPTIONS", 0
        .byte 4, 1, "MODE", 0
        .byte 4, 8, "( ) TEXT    PLAIN TEXT", 0
        .byte 5, 8, "( ) LINES   NUMBERED, AS TYPED", 0
        .byte 6, 8, "( ) BASIC   A BASIC PROGRAM", 0
        .byte 8, 1, "VIEW", 0
        .byte 8, 8, "[ ] WRAP LONG LINES", 0
        .byte 9, 8, "[ ] HEX LINE NUMBERS", 0
        .byte 11, 1, "A KEY OR CLICK SETS AN OPTION;", 0
        .byte 12, 1, "A NEW MODE CONVERTS THE TEXT.", 0
        .byte 14, 1, "RETURN, F1, RUN/STOP: BACK", 0
        .byte $FF

; renum: the lines numbered 10, 20, 30 ... (at most 63999); or, when the
; text had numbers (numd: it came from BASIC or LINES), each line keeps its
; own if it is above the line before, else it gets that one's + 1 (a line
; added in TEXT): GOTO and GOSUB still find their lines
renum:  lda #1                  ; (the first line: its own)
        sta tmp
        lda #0
        sta nnum
        sta nnum+1
        lda TXTTAB
        sta p
        lda TXTTAB+1
        sta p+1
@k:     ldy #1
        lda (p),y
        bne :+
        rts
:       lda #10
        ldx numd
        beq @add
        iny                     ; its own above the one before: kept
        lda tmp
        bne @own
        lda nnum
        cmp (p),y
        iny
        lda nnum+1
        sbc (p),y
        lda #1
        bcs @add
@own:   ldy #3
        lsr tmp
        lda (p),y
        sta nnum+1
        dey
        lda (p),y
        sta nnum
        jmp @nx
@add:   clc
        adc nnum
        sta nnum
        bcc :+
        inc nnum+1
:       lda nnum+1
        cmp #>64000
        bcc :+
        lda #<63999
        sta nnum
        lda #>63999
        sta nnum+1
:       ldy #2
        lda nnum
        sta (p),y
        iny
        lda nnum+1
        sta (p),y
@nx:    ldy #0
        lda (p),y
        tax
        iny
        lda (p),y
        stx p
        sta p+1
        jmp @k

; room: carry clear when the text, spelled out (BASIC's detok), fits
room:   lda TXTTAB
        sta p
        clc
        adc #2
        sta rsum
        lda TXTTAB+1
        sta p+1
        adc #0
        sta rsum+1
@l:     ldy #1
        lda (p),y
        beq @chk
        jsr detok
        lda rsum
        clc
        adc dlen
        sta rsum
        bcc :+
        inc rsum+1
:       lda rsum
        clc
        adc #5
        sta rsum
        bcc :+
        inc rsum+1
:       ldy #0
        lda (p),y
        tax
        iny
        lda (p),y
        stx p
        sta p+1
        jmp @l
@chk:   lda rsum
        cmp #<TEXT_END
        lda rsum+1
        sbc #>TEXT_END
        rts

; load_file: fname from dev: a BASIC program (a PRG, or a file that starts
; with $01 $08 when no type is given) or text (lines ending in CR, LF
; dropped)
load_file:
        lda #0
        jsr open_name
        lda #2
        jsr fopen
        bcc :+
        rts
:       lda #2                  ; (0.81) read through the file API,
        ldx odev                ;  256 bytes a call (common/fbuf.inc)
        jsr fb_init
        lda #0
        sta STATUS              ; (the drive's answer left its EOI)
        sta fb_st
        sta eof
        sta cut
        lda #0
        sta hn
        jsr hget                ; the first bytes
        jsr hget
        lda hb
        sta b0
        lda hb+1
        sta b1
        lda ftype
        cmp #'S'
        beq @tx
        cmp #'U'
        beq @tx
        lda hn
        cmp #2
        bcc @tx
        lda b0
        cmp #$01
        bne @nb
        lda b1
        cmp #$08
        bne @nb
        lda #1                  ; at $0801: a BASIC program
        bne @prg
@tx:    jmp @text
@nb:    lda ftype               ; elsewhere: lines, if it is a PRG, or
        cmp #'P'                ; without a type, if a link follows that
        beq @lines              ; points a little past the address
        jsr hget
        jsr hget
        lda hn
        cmp #4
        bcc @text
        lda eof
        bne @text
        lda hb+3
        sec
        sbc b1
        cmp #2
        bcs @text
        lda b0
        cmp hb+2
        lda b1
        sbc hb+3
        bcs @text
@lines: lda b0
        sta laddr
        lda b1
        sta laddr+1
        lda #2
@prg:   sta mode
        lda TXTTAB
        sta p
        lda TXTTAB+1
        sta p+1
        ldx #2                  ; the bytes read after the address
:       cpx hn
        bcs :+
        lda hb,x
        ldy #0
        sta (p),y
        inc p
        inx
        bne :-
:
        ldy #0
:       lda eof
        bne @bend
        lda p+1
        cmp #>(TEXT_END-1)
        bcs @full
        jsr fget
        ldy #0
        sta (p),y
        inc p
        bne :-
        inc p+1
        bne :-
@full:  lda #M_MEM
        sta msg
@bend:  lda p                   ; (relink ends at the last line)
        sta VARTAB
        lda p+1
        sta VARTAB+1
        jmp @done
@text:  lda #0
        sta mode
        sta numd
        sta lnum
        sta lnum+1
        lda TXTTAB
        sta s
        lda TXTTAB+1
        sta s+1
        lda #0                  ; the bytes read first are text too
        sta lx
        sta hi
@pre:   ldx hi
        cpx hn
        bcs :+
        lda hb,x
        inc hi
        jsr @byte
        bcc @pre
        bcs @tend2
:       lda eof
        bne @tend
        jsr fget
        jsr @byte
        bcc :-
        bcs @tend2
@tend:  ldx lx                  ; the last line without its CR (@line:
        beq @tend2              ; its length in X)
        jsr @line
@tend2: ldy #0                  ; the end
        tya
        sta (s),y
        iny
        sta (s),y
        lda s
        clc
        adc #2
        sta VARTAB
        lda s+1
        adc #0
        sta VARTAB+1
@done:  jsr fclose
        lda fb_st               ; RUN/STOP (xdos64's f_read): no text, no
        cmp #FE_STOP            ;  name (half of it is not to be saved over
        bne :+                  ;  the whole)
        lda #0
        sta flen
        sta ftype
        sta mode
        lda #M_STOPD
        sta msg
        jmp new_text
:       jsr relink
        lda cut
        beq :+
        lda #M_CUT
        sta msg
:       rts

; @byte: a byte of text: CR ends the line (carry set when the memory is
; full), LF and $00 dropped, a line cut at MAXL
@byte:  ldx lx
        cmp #$0D
        beq @line
        cmp #$0A
        beq @ok
        cmp #$00
        beq @ok
        cpx #MAXL
        bcc :+
        lda #1
        sta cut
        bne @ok
:       sta lbuf,x
        inc lx
@ok:    clc
        rts
@line:  txa                     ; room for it and the end?
        clc
        adc #7
        adc s
        sta w
        lda s+1
        adc #0
        cmp #>TEXT_END
        bcc :+
        lda #M_MEM
        sta msg
        sec
        rts
:       ldy #0
        lda #$FF
        sta (s),y
        iny
        sta (s),y
        iny
        lda lnum
        sta (s),y
        iny
        lda lnum+1
        sta (s),y
        stx tmp
        ldx #0
:       cpx tmp
        bcs :+
        iny
        lda lbuf,x
        sta (s),y
        inx
        bne :-
:       iny
        lda #0
        sta (s),y
        iny
        tya
        clc
        adc s
        sta s
        bcc :+
        inc s+1
:       inc lnum
        bne :+
        inc lnum+1
:       lda #0
        sta lx
        clc
        rts

; fget: a byte from the input; eof set after the last one (or an error)
fget:   jsr fb_get
        pha
        jsr READST
        beq :+
        lda #1
        sta eof
:       pla
        rts

; save_file: the text to fname on dev: a BASIC program as a PRG, text as
; its type (USR when it had none), lines ending in CR; the old file
; scratched first
save_file:
        lda #'P'                ; the type as the mode: BASIC and LINES a
        ldx mode                ; PRG, text SEQ if it was one, else USR
        bne :+
        lda ftype
        cmp #'S'
        beq :+
        lda #'U'
:       sta ftype
        ldx #1                  ; "S//PATH/:NAME", else "S:NAME"
        jsr place
        lda nbuf+1
        cmp #'/'
        beq :+
        ldx #2
        jsr place
        lda #':'
        sta nbuf+1
:       lda #'S'
        sta nbuf
        stx nlen
        jsr dos_cmd
        lda #'W'
        jsr open_name
        lda #2
        jsr fopen
        bcc :+
        rts
:
        lda #2                  ; (0.81) written through the file API,
        ldx odev                ;  256 bytes a call (common/fbuf.inc)
        jsr fb_init
        lda TXTTAB
        sta p
        lda TXTTAB+1
        sta p+1
        ldx mode
        beq @text
        lda TXTTAB              ; the load address: BASIC's, or the
        ldy TXTTAB+1            ; lines' own; the links set for it
        dex
        beq :+
        lda laddr
        ldy laddr+1
:       sta dlt
        sty dlt+1
        jsr fput
        tya
        jsr fput
        lda dlt
        sec
        sbc TXTTAB
        sta dlt
        lda dlt+1
        sbc TXTTAB+1
        sta dlt+1
@rec:   ldy #1
        lda (p),y
        beq @last
        dey
        lda (p),y
        clc
        adc dlt
        sta lk
        iny
        lda (p),y
        adc dlt+1
        jsr fput_lk
        ldy #2                  ; the number, the text and its $00
        lda (p),y
        jsr fput
        iny
        lda (p),y
        jsr fput
:       iny
        lda (p),y
        pha
        jsr fput
        pla
        bne :-
        ldy #0
        lda (p),y
        tax
        iny
        lda (p),y
        stx p
        sta p+1
        jmp @rec
@last:  lda #0                  ; the end
        jsr fput
        lda #0
        jsr fput
        jmp @close
@text:  ldy #1                  ; each line's text and a CR
        lda (p),y
        beq @close
        ldy #4
:       lda (p),y
        beq :+
        jsr fput
        iny
        bne :-
:       lda #$0D
        jsr fput
        ldy #0
        lda (p),y
        tax
        iny
        lda (p),y
        stx p
        sta p+1
        jmp @text
@close: jsr fb_flush            ; (the last block)
        jsr CLRCHN
        lda #2
        jsr CLOSE
        jsr dos_status          ; (the command channel still open)
        php
        lda #15
        jsr CLOSE
        plp
        bcs @r
        lda #0
        sta dirty
        lda #M_SAVED
        sta msg
@r:     rts

; fput_lk: the link, lk (low) and A (high), to the output
fput_lk:
        pha
        lda lk
        jsr fput
        pla
        ; (on to fput)

; fput: A to the output, X and Y kept (fb_put: 256 bytes a block)
fput = fb_put

; fopen: file A (2), secondary 2, nbuf: opened, with the command
; channel (15) open beside it, the drive's answer read; carry set (and the
; answer shown) when it failed, both closed again. (Closing the command
; channel closes every file on the drive: fclose closes it last.)
fopen:  sta tmp
        lda #0
        jsr SETNAM
        lda #15
        ldx odev
        ldy #15
        jsr SETLFS
        jsr OPEN
        bcs @no
        lda nlen
        ldx #<nbuf
        ldy #>nbuf
        jsr SETNAM
        lda tmp
        ldx odev
        ldy #2
        jsr SETLFS
        jsr OPEN
        bcs @no
        jsr dos_status
        bcc @r
        jsr fclose
        sec
        rts
@no:    jsr fclose
        lda #M_NODEV
        sta msg
        sec
@r:     rts

; fclose: file 2 and the command channel closed
fclose: jsr CLRCHN
        lda #2
        jsr CLOSE
        lda #15
        jmp CLOSE

; dos_cmd: nbuf (nlen) sent to the drive's command channel, the answer read
dos_cmd:
        lda nlen
        ldx #<nbuf
        ldy #>nbuf
        jsr SETNAM
        lda #15
        ldx odev
        ldy #15
        jsr SETLFS
        jsr OPEN
        bcs :+
        jsr st_read
:       lda #15
        jmp CLOSE

; dos_status: the drive's answer (the command channel open); carry clear
; for 00 and 01 (files scratched), else set and the answer on the status
; line (msg M_DOS)
dos_status:
        jsr st_read
        lda sbuf
        cmp #'0'
        bne @err
        lda sbuf+1
        cmp #'2'
        bcs @err
        clc
        rts
@err:   lda #M_DOS
        sta msg
        sec
        rts

; st_read: the command channel's line into sbuf (file 15 open)
st_read:
        ldx #15
        jsr CHKIN
        ldx #0
        stx lx
        stx STATUS
:       jsr CHRIN
        cmp #$0D
        beq :+
        ldx lx
        cpx #39
        bcs :+
        sta sbuf,x
        inc lx
        jsr READST
        beq :-
:       ldx lx
        lda #0
        sta sbuf,x
        jmp CLRCHN

; ---------------------------------------------------------------------------
; Texts

        .segment "RODATA"

row_lo: .repeat 25, i
        .byte <(SCREEN + i*40)
        .endrepeat
row_hi: .repeat 25, i
        .byte >(SCREEN + i*40)
        .endrepeat

txt_title:  .byte "TXED64 V", TXED_VERSION, "  ", 0
txt_noname: .byte "(NEW)", 0
txt_line:   .byte "LINE ", 0
txt_col:    .byte "  COL ", 0
txt_basic:  .byte "  BASIC", 0
txt_text:   .byte "  TEXT", 0
txt_lines:  .byte "  LINES", 0
mtxt_lo:    .byte <txt_text, <txt_basic, <txt_lines
mtxt_hi:    .byte >txt_text, >txt_basic, >txt_lines
txt_free:   .byte " FREE", 0
txt_conv:   .byte "CONVERTING ...", 0
txt_optst:  .byte "OPTIONS", 0
txt_saveas: .byte "SAVE AS: ", 0
txt_open:   .byte "OPEN: ", 0
txt_ask:    .byte "SAVE CHANGES? Y/N, STOP STAYS", 0

M_MEM   = 1
M_LONG  = 2
M_CODE  = 3
M_SAVED = 4
M_DOS   = 5
M_NODEV = 6
M_CUT   = 7
M_STOP  = 8
M_NOTB  = 9
M_STOPD = 10
msgs:   .word txt_mem, txt_long, txt_code, txt_saved, sbuf, txt_nodev
        .word txt_cut, txt_stop, txt_notb, txt_stopd
txt_mem:   .byte "OUT OF MEMORY", 0
txt_long:  .byte "THE LINE IS FULL", 0
txt_code:  .byte "CODE: THE NEXT KEY GOES IN AS IT IS", 0
txt_saved: .byte "SAVED", 0
txt_stopd: .byte "STOPPED", 0
txt_nodev: .byte "NO DRIVE", 0
txt_cut:   .byte "LONG LINES CUT AT 250", 0
txt_stop:  .byte "NOT SAVED: C= + S SAVES, C= + Q QUITS", 0
txt_notb:  .byte "C= + R RUNS BASIC: F1, THE MODE", 0
txt_pak:   .byte $12, "PRESS A KEY", $92, 0     ; (PETSCII: back from C= + R)
txt_errin: .byte " ERROR IN "
txt_errin_len = * - txt_errin

        .pushseg
        .segment "CODE"
        .include "lineed.inc"   ; typing a name (ask_name)
        .popseg
PORTS_BUSY = 1                  ; the busy cloud while the chooser reads
PORTS_BUSY_HI = 2               ;  (its code with the chooser's, under BASIC)
        .include "ports.inc"

; choose: the file chooser (common/chooser.inc), under BASIC's ROM (out
; while it runs), in the ROM's upper case set; carry clear: fname, flen,
; ftype and dev the file chosen (the drive left in its directory)
VIC_MEMSETUP = $D018
        .segment "CODE"
choose: ldx #7                  ; its pointers are ours ($22-$29): kept
:       lda r,x
        pha
        dex
        bpl :-
        lda VIC_MEMSETUP
        pha
        and #$F1                ; the upper case and graphics set
        ora #$04
        sta VIC_MEMSETUP
        lda dev
        sta ch_drive
        lda #$36                ; BASIC's ROM out, the KERNAL in
        sta R6510
        jsr chooser
        bcs @out
        ldx ch_olen             ; the path: our name, if not too long
        cpx #NAME_MAX+1
        bcs @out
        stx flen
:       dex
        bmi :+
        lda ch_out,x
        sta fname,x
        jmp :-
:       lda ch_drive
        sta dev
        ldx ch_sel              ; its type: S, U, P (else none)
        lda ch_t1,x
        ldx #2
:       cmp ch_types,x
        beq :+
        dex
        bpl :-
        lda #0
:       sta ftype
        clc
@out:   lda #$37                ; BASIC's ROM in (the carry kept)
        sta R6510
        pla
        sta VIC_MEMSETUP
        ldx #0
:       pla
        sta r,x
        inx
        txa
        eor #8
        bne :-
        rts
ch_types: .byte "SUP"

; The file API (0.81, docs/FILEAPI.md): the stub, the switch and the
; block reads and writes, copied to EDITOR after the variables at the
; start (FCODE: no room in HI); FB_BUF, their block, EDITOR's last page
; (QUIT_FX's too: lent only when quitting)
        .segment "FCODE"
FS_FNLEN = FNLEN
FS_BRK  = 1                     ; RUN/STOP ends a read without xdos64 too
FS_DIR  = 1                     ; (0.41) f_dir too: the chooser's (fdir.inc)
        .include "fstub.inc"
FC_NONE = fs_call
FC_DIR  = 1
        .include "fcall.inc"
FB_BUF  = $CB00
        .include "fbuf.inc"
        .include "asname.inc"
; place: the file's name (fname, flen) to nbuf from X on as its drive takes
; it, that drive in odev: a short name's place (GAM:NAME, common/asname.inc),
; else as it is, on dev. X its end. A place alone (GAM:) is left as it is:
; the drive says no
place:  stx pl_x
        ldy flen
        beq @as
        lda fname-1,y
        cmp #':'
        beq @as
        cmp #'/'
        beq @as
        tya
        ldx #<fname
        ldy #>fname
        as_ask dev, #0, @as
        lda FNLEN
        ldx FA
        jmp @cp
@as:    lda #<fname
        sta FNADR
        lda #>fname
        sta FNADR+1
        lda flen
        ldx dev
@cp:    stx odev
        sta pl_n
        ldx pl_x
        ldy #0
:       cpy pl_n
        bcs :+
        lda (FNADR),y
        sta nbuf,x
        inx
        iny
        bne :-
:       rts
pl_x:   .byte 0
pl_n:   .byte 0
odev:   .byte 0                 ; the drive of the name in nbuf
        .assert __FCODE_RUN__ + __FCODE_SIZE__ <= FB_BUF, lderror, "FCODE runs into FB_BUF"

GLYPHS_FONT = 1                 ; (the chooser's: the ROM's upper case set)
        .include "glyphs.inc"
.ifdef FEEDBACK                 ; the feedback line (common/feedback.inc):
        .pushseg                ;  FBLINE loaded from the drive txed64
        .segment "CODE"         ;  came from (app_drv)
.define FB_ID "TXED64 V", TXED_VERSION
        .include "feedback.inc"
        .popseg
.endif
CH_SEGS = 1                     ; its code and variables under BASIC's ROM
CH_KEEP = 1                     ; (0.85) opened again where it was
CH_STAY = 1                     ; the drive left in the file's directory
CH_DCLICK = 25
CH_FDIR = 1                     ; (0.41) the directory through the file API
                                ;  (common/fdir.inc)
ch_p    = r
ch_q    = s
ch_t    = scr
ch_c    = w
        .segment "CHCODE"
ch_t_title: .byte "TXED64 V", TXED_VERSION, " OPEN", 0
        .include "fdir.inc"
        .include "chooser.inc"

; ---------------------------------------------------------------------------

        .segment "BSS"
dev:     .res 1
rcol:    .res 1                 ; color_row's colour
old_border: .res 1
old_bg:  .res 1
old_mem: .res 2                 ; MEMSIZ as it was
app_drv: .res 1                 ; the drive it came from (feedback.inc)
rn_cur:  .res 2                 ; C= + R: the place, IERROR as it was,
rn_top:  .res 2                 ;  how the program ended
rn_old:  .res 2
rn_err:  .res 1
mode:    .res 1                 ; 0 TEXT, 1 BASIC (tokenized, numbers), 2 LINES (numbers, as typed)
numd:    .res 1                 ; TEXT: its lines have numbers of their own
hexn:    .res 1                 ; line numbers in hex
wrap:    .res 1                 ; long lines wrap (else one row each, hoff)
hoff:    .res 1                 ; without wrap: the first column shown
sbfull:  .res 1                 ; the scroll bar: lines to count again
sbgeo:   .res 1                 ;  drawn again
sb_on:   .res 1                 ;  shown (the text longer than the screen)
sb_mode: .res 1                 ;  held: 1-2 arrows, 3-4 track, 5 thumb
mheld:   .res 1                 ;  (mouse_poll: held on it)
sb_rep:  .res 1                 ;  frames to the next step
sb_lines: .res 2                ; the text's lines
sb_topi: .res 2                 ; the top line's number (from 0)
sb_top:  .res 2                 ; the top as last counted
sb_max:  .res 2                 ; the highest top
sb_size: .res 1                 ; the thumb's cells
sb_room: .res 1                 ; the cells it moves in
sb_pos:  .res 1                 ; its first cell
sb_grab: .res 1                 ; where on it it was taken
tgt:     .res 2
tq:      .res 2
tm:      .res 1
tc:      .res 1
tr:      .res 1
dv:      .res 2
dvd:     .res 1
mt:      .res 1
tw:      .res 1                 ; the text's columns: 40, 39
in_opts: .res 1                 ; the options page is up
okey:    .res 1                 ; opt_click: the key a click stands for
dirty:   .res 1                 ; changes not saved
msg:     .res 1                 ; the message on the status line (M_...)
tcbm:    .res 1                 ; tests: the next key as with C= held
c_held:  .res 1
key:     .res 1
ins_arm: .res 1
ins_code: .res 1
idx:     .res 2                 ; the cursor's line, counted from 0
lnum:    .res 2                 ; its number
nnum:    .res 2
cpos:    .res 1                 ; the cursor in lbuf
llen:    .res 1
ldirty:  .res 1
col:     .res 1
cnt:     .res 1
pg_n:    .res 2                 ; k_pgup: lines still to go
tmp:     .res 2
dtmp:    .res 1
pv:      .res 2
lx:      .res 1
osize:   .res 1
nsize:   .res 1
dl:      .res 2
mlen:    .res 2
rflag:   .res 1
want_click: .res 1             ; getkey: a click ends the wait
hold:    .res 1                 ; frames to drop keys after port 1
mb_prev: .res 1                 ; the left button, last frame
mrow:    .res 1                 ; t_click: the cursor's screen row
pc_t:    .res 1                 ; (ports.inc)
pc_w:    .res 1
crow:    .res 1                 ; the cursor line's first row ($FF: none)
lrows:   .res 1
row:     .res 1
off:     .res 1
wlen:    .res 1
scol:    .res 1
xsave:   .res 1
ysave:   .res 1
ch:      .res 1
inq:     .res 1
raw:     .res 1
data:    .res 1
tok:     .res 1
mend:    .res 1
dlen:    .res 1
tlen:    .res 1
jlen:    .res 1
eof:     .res 1
cut:     .res 1
b0:      .res 1
b1:      .res 1
hn:      .res 1
hi:      .res 1
laddr:   .res 2                 ; LINES: the file's load address
lk:      .res 1
nmode:   .res 1
flen:    .res 1
ftype:   .res 1
nlen = le_len                   ; (lineed.inc)
nbuf:    .res 72                ; (a path of 63, "S", ",U,W")

; At $C000 (EDITOR, docs/SYS.md: free RAM BASIC does not use). Not in the
; tape buffer: the shells' launcher is there when xdos64 is not loaded,
; and quitting goes back through it (IERROR)
        .segment "TAPE"
jbuf:    .res 256               ; (moved here: room in HI)
dbuf:    .res 256               ; (moved here too)
lbuf:    .res 256
tbuf:    .res 256
kw_off:  .res NKW               ; where each keyword starts in RESLST
kw_head: .res 128              ; kw_init: the first keyword per letter
kw_next: .res NKW               ; the next with the same letter
mk:      .res 1
cscr:    .res 2                 ; the cursor's cell, as last drawn
didx:    .res 2                 ; idx, crow, lrows as last drawn
dcrow:   .res 1
dlrows:  .res 1
nr:      .res 1                 ; (moved: the new line's rows)
nscr:    .res 1                 ; (moved: scrolled)
tdirty:  .res 1                 ; dirty as the title shows it
fname:   .res NAME_MAX
sbuf:    .res 40
dig:     .res 6
hb:      .res 4                 ; the file's first bytes
dlt:     .res 2
rsum:    .res 2
eold:    .res 1
enew:    .res 1

