; ===========================================================================
; vi128 - a small vi for the C128's own mode, on the 80-column screen
; (docs/VI128.md). Our own, written from scratch.
;
; Command mode, insert mode (i a o O I A), the ex line (:w :q :e ...),
; motions, operators (d c y with a motion), counts, one-level undo, repeat,
; / ? n N. SEQ text files (PETSCII; ASCII with /A or :set ascii), from the
; drive it was loaded from. `VI128 NAME` from CLI128 (the argument
; convention, docs/SHELL.md), or RUN"VI128" from BASIC 7; back with RTS.
;
; The screen: the VDC written directly (80 x 25: 24 rows of text, the
; status and command line under them), the 128's lower case set
; (attribute bit 7). Started on the 40-column screen it says so there and
; swaps (SWAPPER), and swaps back at the end; on 80 columns, 2 MHz.
; Memory: one configuration while it runs, the MMU at $0E (bank 0's RAM to
; $BFFF, the I/O and the KERNAL in), the 128's own put back at the end.
;
; The text: from tbeg (after the program) up, lines ending in CR, always
; at least one line; at the top of memory the yank ([ylo, TOP)) and under
; it the undo's old text ([ulo, ylo)). In insert mode the text has a gap
; at the cursor ([gap_lo, gap_hi)): typing fills it; ESC closes it.
; Built for C128 mode only (c128/sys.inc, apps/vi128/vi128.cfg: at $1C01).
; ===========================================================================

        .include "sys.inc"      ; c128/sys.inc (-I c128)
        .include "proginfo.inc"
        .include "version.inc"

.define LC(c) ((c) - $20)       ; a vi key in lower case: 'a' is PETSCII $41
.define UC(c) ((c) + $80)       ; in capitals: 'A' is $C1

CR      = $0D
K_ESC   = $1B
K_LARR  = $5F                   ; the left arrow key, ESC's other
K_DEL   = $14
K_STOP  = $03
K_UP    = $91
K_DOWN  = $11
K_LEFT  = $9D
K_RIGHT = $1D
K_HOME  = $13
K_CTRLB = $02
K_CTRLD = $04
K_CTRLF = $06
K_CTRLG = $07
K_CTRLU = $15
K_TILDE = $7E                   ; (the 128 has no such key: SHIFT + up
                                ;  arrow, pi: $DE, $FF)
K_PI    = $DE
K_PI2   = $FF
TILDE_MAX = 80

K_HELP  = $84                   ; the HELP key, F1, F7 (their codes: KEYCHK
K_F1    = $85                   ;  lets them through as keys)
K_F7    = $88
CIA1_PRA = $DC00                ; CIA 1's port A (the keyboard's rows)
VDC_A   = $D600                 ; the VDC: its register (write), status (read)
VDC_D   = $D601                 ;  and the register's value
VIC_CLK = $D030                 ; the VIC's clock register: bit 0 2 MHz

CR_RAM0 = $0E                   ; MMU: bank 0's RAM to $BFFF, I/O, KERNAL
TOP     = $C000                 ; the RAM's end in that configuration
ROWS    = 24                    ; text rows (row 24: the status line)
NAME_MAX = 16
LINE_MAX = 76                   ; the ex line and the search
HALF    = 12                    ; CTRL-D, CTRL-U
HIST_N  = 8                     ; the ex lines kept (CRSR UP on the : line)
DOT_MAX = 120                   ; the keys of the last change
QZP_AT  = $02                   ; BASIC's zero page kept and given back
QZP_N   = 41                    ;  ($02-$2A, as the languages' C128 builds)

; ---- 16-bit helpers --------------------------------------------------------
.ifndef VI_RX
VI_RX = 1                       ; the patterns (match.inc)
.endif
.macro ld16 dst, src
        lda src
        sta dst
        lda src+1
        sta dst+1
.endmacro
.macro ldi16 dst, val
        lda #<(val)
        sta dst
        lda #>(val)
        sta dst+1
.endmacro
.macro add16 dst, aa, bb
        clc
        lda aa
        adc bb
        sta dst
        lda aa+1
        adc bb+1
        sta dst+1
.endmacro
.macro sub16 dst, aa, bb
        sec
        lda aa
        sbc bb
        sta dst
        lda aa+1
        sbc bb+1
        sta dst+1
.endmacro
.macro cmp16 aa, bb             ; carry set: aa >= bb
        lda aa
        cmp bb
        lda aa+1
        sbc bb+1
.endmacro
; (no labels in them: they would end the @ labels' scope; the skip's
; length by the operand's size: p q s d r t rxz: page 0)
.macro inc16 aa
        inc aa
  .if .xmatch({aa},p) || .xmatch({aa},q) || .xmatch({aa},s) || .xmatch({aa},d) || .xmatch({aa},r) || .xmatch({aa},t) || .xmatch({aa},rxz)
        .byte $D0, 2            ; (bne over the inc)
  .else
        .byte $D0, 3
  .endif
        inc aa+1
.endmacro
.macro dec16 aa
        lda aa
  .if .xmatch({aa},p) || .xmatch({aa},q) || .xmatch({aa},s) || .xmatch({aa},d) || .xmatch({aa},r) || .xmatch({aa},t) || .xmatch({aa},rxz)
        .byte $D0, 2
  .else
        .byte $D0, 3
  .endif
        dec aa+1
        dec aa
.endmacro

        .segment "ZEROPAGE"
p:      .res 2                  ; pointers (BASIC's zero page, kept)
q:      .res 2
s:      .res 2                  ; move's source and destination
d:      .res 2
r:      .res 2                  ; the renderer's
t:      .res 2
rxz:    .res 2                  ; (regex.inc's)

        .segment "LOADADDR"
        .word $1C01             ; (BASIC 7's start)

        .include "vi128.r64.inc"        ; its title
        .segment "EXEHDR"
        prog_info "+PNCEIDAFKLH !CV"

; ===========================================================================
        .segment "CODE"

start:  lda MMU_CR              ; one configuration while it runs (first:
        ldx #CR_RAM0            ;  the program goes on past $4000)
        stx MMU_CR
        sta mmu_save
        tsx
        stx sp_save
        ldx #QZP_N-1            ; BASIC's zero page, given back at the end
:       lda QZP_AT,x
        sta zp_save,x
        dex
        bpl :-
        lda FA                  ; the drive VI128 came from
        cmp #8
        bcs :+
        lda #8
:       sta dev
        jsr clear_vars
        jsr parse_args          ; (BUF and COUNT before anything else)
        lda #0                  ; LOAD, OPEN: the data and the name in bank 0
        tax
        jsr SETBNK
        sei                     ; HELP, F1 and F7 as keys, not texts (keychk)
        lda KEYCHK
        sta kc_jmp+1
        lda KEYCHK+1
        sta kc_jmp+2
        lda #<keychk
        sta KEYCHK
        lda #>keychk
        sta KEYCHK+1
        cli
        lda MODE                ; C= + SHIFT and CTRL-S off
        sta locks_save
        lda #$C0
        sta MODE
        lda RPTFLG              ; every key repeats
        sta rpt_save
        lda #$80
        sta RPTFLG
        lda VIC_CLK
        sta clk_save
        lda #0
        sta swapped
        bit MODE80
        bmi @fast
        ldx #0                  ; on 40 columns: said there, then swapped
:       lda txt_40,x
        beq :+
        jsr CHROUT
        inx
        bne :-
:       jsr SWAPPER
        lda #$80
        sta swapped
        bne @vdc
@fast:  lda clk_save            ; 80 columns: 2 MHz
        ora #1
        sta VIC_CLK
@vdc:   jsr vdc_init
        lda flen
        beq :+
        jsr file_load
        jmp @go
:       jsr text_new
@go:    jsr top_of_text
        lda #1
        sta redraw
        jmp cmd_loop

; quit: everything given back, RTS to the SYS (BASIC 7, or CLI128 by READY)
quit:   ldx sp_save
        txs
        sei
        lda kc_jmp+1
        sta KEYCHK
        lda kc_jmp+2
        sta KEYCHK+1
        cli
        ldx #10                 ; the cursor's mode as it was
        lda r10_save
        jsr vdc_set
        lda #0
        sta NDX
        sta QTSW
        sta INSRT
        sta RVS
        lda #$93                ; (the screen editor's: cleared, its cursor)
        jsr CHROUT
        bit swapped
        bpl :+
        jsr SWAPPER
        lda #CR
        jsr CHROUT
:       lda clk_save
        sta VIC_CLK
        lda locks_save
        sta MODE
        lda rpt_save
        sta RPTFLG
        lda #0
        sta NDX
        ldx #QZP_N-1
:       lda zp_save,x
        sta QZP_AT,x
        dex
        bpl :-
        lda mmu_save            ; the 128's configuration back (quit is
        sta MMU_CR              ;  below $4000: BASIC 7's ROM there now)
        rts

; keychk: the keyboard scan's (KEYCHK, from its IRQ, bank 15): HELP, F1 and F7
; into the buffer as their codes, every other key on to the 128's own
keychk: cmp #K_HELP
        beq kc_mine
        cmp #K_F1
        beq kc_mine
        cmp #K_F7
        beq kc_mine
kc_jmp: jmp $FFFF               ; (the vector as it was)
kc_mine:  ldx NDX
        cpx XMAX
        bcs :+
        sta KEYD,x
        inc NDX
:       lda #$7F                ; (as the 128's scan ends)
        sta CIA1_PRA
        rts
        .assert * < $4000, error, "quit and keychk must be below $4000"

clear_vars:
        ldx #0
        txa
:       sta vars,x
        inx
        cpx #vars_end-vars
        bne :-
        ldi16 ylo, TOP
        ldi16 ulo, TOP
        lda #80
        sta width
        lda #'S'
        sta ftype
        lda #$FF
        sta ftyp
        lda #0
        sta icount
        sta rmode
        lda #2                  ; > and <: 2 spaces (:set sw=n)
        sta sw
        rts

; parse_args: BUF from COUNT on: NAME (or "NAME"), then /A (ASCII) and
; /Dn (the drive); run from BASIC (BUF's first byte a token): none
parse_args:
        lda BUF
        bpl :+
        rts
:       ldy COUNT
        jsr @sp
        ldx #0
        lda BUF,y
        beq @got
        cmp #'"'
        bne @plain
        iny
:       lda BUF,y
        beq @got
        iny
        cmp #'"'
        beq @got
        jsr @add
        jmp :-
@plain: lda BUF,y
        beq @got
        cmp #' '
        beq @got
        jsr @add
        iny
        bne @plain
@got:   stx flen
@opt:   jsr @sp
        lda BUF,y
        cmp #'/'
        bne @r
        lda BUF+1,y
        iny
        iny
        cmp #'A'
        bne :+
        lda #1
        sta ascii
        bne @opt
:       cmp #'D'
        bne @opt
        lda #0
        sta t
:       lda BUF,y
        sec
        sbc #'0'
        cmp #10
        bcs :+
        sta t+1
        lda t
        asl a
        asl a
        adc t
        asl a
        adc t+1
        sta t
        iny
        bne :-
:       lda t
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

; ===========================================================================
; The VDC

; vdc_set: register X = A
vdc_set: stx VDC_A
:       bit VDC_A
        bpl :-
        sta VDC_D
        rts

; vdc_get: A = register X
vdc_get: stx VDC_A
:       bit VDC_A
        bpl :-
        lda VDC_D
        rts

; vdc_addr: the VDC's RAM address A (low) Y (high), register 31 chosen
vdc_addr:
        pha
        tya
        ldx #18
        jsr vdc_set
        pla
        ldx #19
        jsr vdc_set
        ldx #31
        stx VDC_A
        rts

; vdc_put: A into the VDC's RAM, at the address, which counts on
vdc_put: bit VDC_A
        bpl vdc_put
        sta VDC_D
        rts

; vdc_init: where the screen and its attributes are (the screen editor's),
; the attributes all one colour in the lower case set, the cursor blinking
vdc_init:
        ldx #12
        jsr vdc_get
        sta scr+1
        ldx #13
        jsr vdc_get
        sta scr
        ldx #20
        jsr vdc_get
        sta atr+1
        ldx #21
        jsr vdc_get
        sta atr
        ldx #10
        jsr vdc_get
        sta r10_save
        and #$1F
        ora #$60                ; blinking, as the screen editor's
        sta r10_on
        jsr vdc_set
        lda COLOR               ; the text colour (the VDC's, in 80 columns)
        and #$0F
        ora #$80                ; the second set: lower case
        sta attr
; attr_fill: every cell's attribute attr
attr_fill:
        lda atr
        ldy atr+1
        jsr vdc_addr
        lda attr
        ldy #<2000
        ldx #>2000+1
:       jsr vdc_put
        dey
        bne :-
        dex
        bne :-
        rts

; rowaddr: A Y = the screen's address of row A
rowaddr:
        tax
        clc
        lda mul80_lo,x
        adc scr
        pha
        lda mul80_hi,x
        adc scr+1
        tay
        pla
        rts

; pet2scr: the PETSCII byte A as a screen code of the lower case set; the
; control codes reversed
pet2scr:
        cmp #$20
        bcc @ctl
        cmp #$40
        bcc @r                  ; $20-$3F the same
        cmp #$60
        bcc @m40                ; $40-$5F -> $00-$1F
        cmp #$80
        bcc @m20                ; $60-$7F -> $40-$5F
        cmp #$A0
        bcc @ctl2               ; $80-$9F: control
        cmp #$C0
        bcc @m40                ; $A0-$BF -> $60-$7F
        cmp #$FF
        beq @pi
        and #$7F                ; $C0-$FE -> $40-$7E
@r:     rts
@m40:   sec
        sbc #$40
        rts
@m20:   sec
        sbc #$20
        rts
@ctl:   ora #$80                ; $00-$1F: @ A B ... reversed
        rts
@ctl2:  and #$1F                ; $80-$9F: reversed too
        ora #$80
        rts
@pi:    lda #$5E
        rts

; asc2scr: an ASCII byte of our texts as a screen code (lower case set)
asc2scr:
        cmp #$60
        bcc :+
        and #$1F                ; a-z -> 1-26
        rts
:       cmp #$40
        bcc :+
        cmp #$5B
        bcc :+                  ; A-Z the same
        and #$1F
:       cmp #$40
        bne :+
        lda #0
:       rts

; ===========================================================================
; The text

; move: mlen bytes from s to d, overlapping or not (s and d changed)
move:   lda mlen
        ora mlen+1
        beq @r
        lda d+1
        cmp s+1
        bcc @fwd
        bne @back
        lda d
        cmp s
        bcc @fwd
        beq @r
@back:  clc                     ; upwards: from the end
        lda s+1
        adc mlen+1
        sta s+1
        clc
        lda d+1
        adc mlen+1
        sta d+1
        ldy mlen
        beq @bp
@bl:    dey
        lda (s),y
        sta (d),y
        cpy #0
        bne @bl
@bp:    ldx mlen+1
        beq @r
@bpl:   dec s+1
        dec d+1
        ldy #$FF
@bpi:   lda (s),y
        sta (d),y
        dey
        cpy #$FF
        bne @bpi
        dex
        bne @bpl
@r:     rts
@fwd:   ldy #0
        ldx mlen+1
        beq @fr
@fp:    lda (s),y
        sta (d),y
        iny
        bne @fp
        inc s+1
        inc d+1
        dex
        bne @fp
@fr:    ldx mlen
        beq @r
@fl:    lda (s),y
        sta (d),y
        iny
        dex
        bne @fl
        rts

; crcount: ncr += the CRs in [p, p + mlen) (p changed)
crcount:
        ld16 t, mlen
@l:     lda t
        ora t+1
        beq @r
        ldy #0
        lda (p),y
        cmp #CR
        bne :+
        inc16 ncr
:       inc16 p
        dec16 t
        jmp @l
@r:     rts

; text_new: one empty line
text_new:
        jsr mk_clear
        ldi16 tend, tbeg
        lda #CR
        sta tbeg
        inc16 tend
        ldi16 nlines, 1
        lda #0
        sta dirty
        jsr undo_drop
        ; (on)
; gap_none: no gap (command mode)
gap_none:
        ld16 gap_lo, tend
        ld16 gap_hi, tend
        rts

; top_of_text: the cursor and the screen at the first line
top_of_text:
        ldi16 cp, tbeg
        ldi16 ls, tbeg
        ldi16 top, tbeg
        lda #0
        sta cl
        sta cl+1
        sta topln
        sta topln+1
        sta leftcol
        sta want
        jmp first_nb

; undo_drop: no undo (its memory freed)
undo_drop:
        lda #0
        sta u_ok
        ld16 ulo, ylo
        rts

; lineend: p = the CR of the line p is in (command mode)
lineend:
        ldy #0
@l:     lda (p),y
        cmp #CR
        beq @r
        inc16 p
        jmp @l
@r:     rts

; le_of_cp: p = the CR of the cursor's line
le_of_cp:
        ld16 p, cp
        jmp lineend

; prevline: p (a line's start, not the first) = the start of the line before
prevline:
        dec16 p                 ; the CR before it
; linestart: p = the start of the line p is in
linestart:
@l:     lda p
        cmp #<tbeg
        bne :+
        lda p+1
        cmp #>tbeg
        beq @r
:       lda p
        bne :+
        dec p+1
:       dec p
        ldy #0
        lda (p),y
        cmp #CR
        bne @l
        inc16 p
@r:     rts

; nextline: p = the start of the line after p's (tend after the last)
nextline:
        jsr lineend
        inc16 p
        rts

; is_last: carry set when the line at ls is the last; p = the next one's
; start
is_last:
        ld16 p, ls
        jsr lineend
        inc16 p
        cmp16 p, tend
        rts

; locate: cl and ls from cp (the text counted from its start)
locate: ldi16 p, tbeg
        ldi16 ls, tbeg
        lda #0
        sta cl
        sta cl+1
@l:     cmp16 p, cp
        bcs @r
        ldy #0
        lda (p),y
        inc16 p
        cmp #CR
        bne @l
        inc16 cl
        ld16 ls, p
        jmp @l
@r:     rts

; goto_line: ls and cl at line n (0 on; the last if fewer)
goto_line:
        ldi16 p, tbeg
        lda #0
        sta cl
        sta cl+1
@l:     ld16 ls, p
        cmp16 cl, n
        bcs @r
        jsr nextline
        cmp16 p, tend
        bcs @r
        inc16 cl
        jmp @l
@r:     rts


; first_nb: cp = the line's first character that is not a space
first_nb:
        ld16 p, ls
        ldy #0
@l:     lda (p),y
        cmp #' '
        bne @r
        inc16 p
        jmp @l
@r:     ld16 cp, p
        ; (on)
; norm: the cursor on a character of its line (on the CR only when the
; line is empty), at most column 255
norm:   cmp16 cp, tend
        bcc :+
        ld16 cp, tend
        dec16 cp
        jsr locate
:       cmp16 cp, ls
        bcs :+
        ld16 cp, ls
:       jsr le_of_cp
        lda p
        cmp cp
        bne @c
        lda p+1
        cmp cp+1
        bne @c
        lda p                   ; on the CR: back one, unless the line is empty
        cmp ls
        bne :+
        lda p+1
        cmp ls+1
        beq @c
:       dec16 cp
@c:     sub16 t, cp, ls
        lda t+1
        beq @r
        clc
        lda ls
        adc #255
        sta cp
        lda ls+1
        adc #0
        sta cp+1
@r:     rts

; getcol: A = the cursor's column (255 at most)
getcol: sub16 t, cp, ls
        lda t+1
        beq :+
        lda #255
        rts
:       lda t
        rts

; cp_at_ls: Z set when the cursor is at its line's start
cp_at_ls:
        lda cp
        cmp ls
        bne :+
        lda cp+1
        cmp ls+1
:       rts

; change: the text [chg_p, chg_p + chg_d) replaced by chg_rn copies of
; chg_rlen bytes at chg_src; the old text kept for the undo (when there is
; room for it); carry set when the text would not fit (nothing changed)
change: lda #0
        sta chg_i
        sta chg_i+1
        ld16 t, chg_rn
@m:     lda t
        ora t+1
        beq @md
        add16 chg_i, chg_i, chg_rlen
        bcc *+5
        jmp @full
        dec16 t
        jmp @m
@md:    jsr undo_drop
        add16 t, tend, chg_i    ; fits: tend + i <= ylo + d
        bcc *+5
        jmp @full
        add16 q, ylo, chg_d
        cmp16 q, t
        bcs *+5
        jmp @full
        sub16 q, ylo, chg_d     ; room for the undo: tend <= ylo - d
        cmp16 q, tend
        bcc @nou
        ld16 s, chg_p
        ld16 d, q
        ld16 mlen, chg_d
        jsr move
        ld16 ulo, q
        lda #1
        sta u_ok
        ld16 u_pos, chg_p
        ld16 u_dlen, chg_d
        ld16 u_ilen, chg_i
        jmp @cnt
@nou:   lda #<m_noundo
        ldy #>m_noundo
        jsr msg_set
@cnt:   lda #0
        sta ncr
        sta ncr+1
        ld16 p, chg_p
        ld16 mlen, chg_d
        jsr crcount
        sub16 nlines, nlines, ncr
        add16 s, chg_p, chg_d   ; the rest moved
        add16 d, chg_p, chg_i
        sub16 mlen, tend, s
        jsr move
        sub16 tend, tend, chg_d
        add16 tend, tend, chg_i
        ld16 q, chg_p           ; the new text
        ld16 t, chg_rn
@c:     lda t
        ora t+1
        beq @cd
        ld16 s, chg_src
        ld16 d, q
        ld16 mlen, chg_rlen
        jsr move
        add16 q, q, chg_rlen
        dec16 t
        jmp @c
@cd:    lda #0
        sta ncr
        sta ncr+1
        ld16 p, chg_p
        ld16 mlen, chg_i
        jsr crcount
        add16 nlines, nlines, ncr
        ld16 mk_at, chg_p
        ld16 mk_old, chg_d
        ld16 mk_new, chg_i
        jsr mk_fix
        jsr gap_none
        lda #1
        sta dirty
        sta redraw
        sta chg
        clc
        rts
@full:  lda #<m_full
        ldy #>m_full
        jsr msg_set
        sec
        rts

; yank_set: [yk_p, yk_p + yk_len) into the yank (A: 1 lines), the undo's
; text moved under it; carry set when it did not fit
yank_set:
        sta yk_lw
        sec
        lda #<TOP
        sbc yk_len
        sta yk_lo
        lda #>TOP
        sbc yk_len+1
        sta yk_lo+1
        sub16 yk_u, ylo, ulo
        sub16 yk_nu, yk_lo, yk_u
        cmp16 yk_nu, tend
        bcs @mv
        jsr undo_drop
        lda #0
        sta yk_u
        sta yk_u+1
        ld16 yk_nu, yk_lo
        cmp16 yk_lo, tend
        bcs @mv
        lda #<m_ybig
        ldy #>m_ybig
        jsr msg_set
        sec
        rts
@mv:    ld16 s, ulo
        ld16 d, yk_nu
        ld16 mlen, yk_u
        jsr move
        ld16 ulo, yk_nu
        ld16 ylo, yk_lo
        ld16 s, yk_p
        ld16 d, ylo
        ld16 mlen, yk_len
        jsr move
        ld16 ylen, yk_len
        lda yk_lw
        sta ylw
        lda #0
        sta ncr
        sta ncr+1
        ld16 p, ylo
        ld16 mlen, ylen
        jsr crcount
        ld16 ycr, ncr
        clc
        rts

; do_undo: the last change undone (a second u does it again)
do_undo:
        lda u_ok
        bne :+
        lda #<m_noundo
        ldy #>m_noundo
        jmp msg_set
:       add16 t, tend, u_dlen   ; room: tend + dlen + ilen <= ylo
        add16 t, t, u_ilen
        cmp16 ylo, t
        bcs :+
        lda #<m_full
        ldy #>m_full
        jmp msg_set
:       ld16 mk_at, u_pos
        ld16 mk_old, u_ilen
        ld16 mk_new, u_dlen
        jsr mk_fix
        lda #0
        sta ncr
        sta ncr+1
        ld16 p, u_pos
        ld16 mlen, u_ilen
        jsr crcount
        sub16 nlines, nlines, ncr
        add16 un_at, u_pos, u_ilen      ; the old text in after the new
        ld16 s, un_at
        add16 d, un_at, u_dlen
        sub16 mlen, tend, un_at
        jsr move
        add16 tend, tend, u_dlen
        ld16 s, ulo
        ld16 d, un_at
        ld16 mlen, u_dlen
        jsr move
        lda #0
        sta ncr
        sta ncr+1
        ld16 p, un_at
        ld16 mlen, u_dlen
        jsr crcount
        add16 nlines, nlines, ncr
        sub16 ulo, ylo, u_ilen          ; the new into the undo
        ld16 s, u_pos
        ld16 d, ulo
        ld16 mlen, u_ilen
        jsr move
        ld16 s, un_at                   ; and out of the text
        ld16 d, u_pos
        sub16 mlen, tend, un_at
        jsr move
        sub16 tend, tend, u_ilen
        ld16 t, u_ilen
        ld16 u_ilen, u_dlen
        ld16 u_dlen, t
        jsr gap_none
        ld16 cp, u_pos
        lda #1
        sta dirty
        sta redraw
        cmp16 cp, tend
        bcc :+
        ld16 cp, tend
        dec16 cp
:       jsr locate
        jmp norm

; gap_open: the gap at cp (the text after it moved up under the undo)
gap_open:
        sub16 mlen, tend, cp
        sub16 gap_hi, ulo, mlen
        ld16 s, cp
        ld16 d, gap_hi
        jsr move
        ld16 gap_lo, cp
        ld16 tend, ulo
        rts

; gap_close: the text after the gap moved down to it
gap_close:
        sub16 mlen, tend, gap_hi
        ld16 s, gap_hi
        ld16 d, gap_lo
        jsr move
        add16 tend, gap_lo, mlen
        jmp gap_none

; ===========================================================================
; The screen

; rgap: r over the gap
rgap:   lda r
        cmp gap_lo
        bne :+
        lda r+1
        cmp gap_lo+1
        bne :+
        ld16 r, gap_hi
:       rts

; rget: A = the byte at r, r on; carry set at the text's end
rget:   jsr rgap
        lda r
        cmp tend
        bne :+
        lda r+1
        cmp tend+1
        bne :+
        sec
        rts
:       ldy #0
        lda (r),y
        inc16 r
        clc
        rts

; render_all: every row; render: rows from r_row (only that one with
; r_one), the text from r, its line number r_ln
render_all:
        ld16 r, top
        ld16 r_ln, topln
        lda #0
        sta r_row
        sta r_one
        sta r_eot
render:
@row:   lda r_row
        cmp #ROWS
        bcc :+
        rts
:       jsr rowaddr
        jsr vdc_addr
        lda #80
        sta r_left
        lda r_eot
        beq @txt
        lda #'-'                ; past the end
        jsr vdc_put
        dec r_left
        jmp @cr
@txt:   lda nu
        beq @nonu
        ld16 n, r_ln
        inc16 n
        jsr dec5
        ldx #0
:       lda dbuf,x
        jsr vdc_put
        inx
        cpx #5
        bne :-
        lda #' '
        jsr vdc_put
        lda #74
        sta r_left
@nonu:  ldx leftcol
        beq @chars
@skip:  stx r_x
        jsr rget
        bcs @end
        cmp #CR
        beq @cr
        ldx r_x
        dex
        bne @skip
@chars: jsr rget
        bcs @end
        cmp #CR
        beq @cr
        jsr pet2scr
        jsr vdc_put
        dec r_left
        bne @chars
@rest:  jsr rget
        bcs @end
        cmp #CR
        bne @rest
        beq @next
@end:   lda #1
        sta r_eot
@cr:    ldx r_left
        beq @next
        lda #' '
:       jsr vdc_put
        dex
        bne :-
@next:  inc r_row
        inc16 r_ln
        jsr rgap
        lda r
        cmp tend
        bne :+
        lda r+1
        cmp tend+1
        bne :+
        lda #1
        sta r_eot
:       lda r_one
        bne :+
        jmp @row
:       rts

; dec5: n as 5 digits in dbuf, leading spaces; X = the first digit's place
dec5:   ldx #0
@d:     lda #'0'
        sta dbuf,x
@s:     lda n
        sec
        sbc p10lo,x
        tay
        lda n+1
        sbc p10hi,x
        bcc @n
        sty n
        sta n+1
        inc dbuf,x
        jmp @s
@n:     inx
        cpx #5
        bne @d
        ldx #0
@z:     lda dbuf,x
        cmp #'0'
        bne @r
        cpx #4
        beq @r
        lda #' '
        sta dbuf,x
        inx
        bne @z
@r:     rts

; fixview: the screen moved so that the cursor is on it
fixview:
        jsr getcol
        sta fv_c
        cmp leftcol
        bcs @r1
        sta leftcol
        lda #1
        sta redraw
        bne @v
@r1:    sec
        sbc leftcol
        cmp width
        bcc @v
        lda fv_c
        sec
        sbc width
        clc
        adc #10
        sta leftcol
        lda #1
        sta redraw
@v:     cmp16 cl, topln
        bcs @dn
        ld16 top, ls
        ld16 topln, cl
        lda #1
        sta redraw
        rts
@dn:    sub16 t, cl, topln
        lda t+1
        bne @far
        lda t
        cmp #ROWS
        bcs :+
        rts
:       cmp #ROWS*2
        bcs @far
        sec
        sbc #ROWS-1
        sta fv_c
@adv:   ld16 p, top
        jsr nextline
        ld16 top, p
        inc16 topln
        dec fv_c
        bne @adv
        lda #1
        sta redraw
        rts
@far:   ld16 top, ls
        ld16 topln, cl
        lda #12
        sta fv_c
@bk:    lda top
        cmp #<tbeg
        bne :+
        lda top+1
        cmp #>tbeg
        beq @fd
:       ld16 p, top
        jsr prevline
        ld16 top, p
        dec16 topln
        dec fv_c
        bne @bk
@fd:    lda #1
        sta redraw
        rts

; show: the screen, the status line and the cursor brought up to date
; (not while a change is repeated)
show:   lda replay
        bne @r
        jsr fixview
        lda redraw
        beq @one
        jsr render_all
        lda #0
        sta redraw
        sta redraw1
        beq @st
@one:   lda redraw1
        beq @st
        ld16 r, ls
        ld16 r_ln, cl
        lda cl
        sec
        sbc topln
        sta r_row
        lda #1
        sta r_one
        lda #0
        sta r_eot
        sta redraw1
        jsr render
@st:    jsr status
        jmp place_cursor
@r:     rts

; place_cursor: the VDC's cursor at the text cursor
place_cursor:
        lda cl
        sec
        sbc topln
        jsr rowaddr
        sta t
        sty t+1
        jsr getcol
        sec
        sbc leftcol
        ldx nu
        beq :+
        clc
        adc #6
:       clc
        adc t
        sta t
        bcc :+
        inc t+1
:
cursor_t:
        ldx #14
        lda t+1
        jsr vdc_set
        ldx #15
        lda t
        jmp vdc_set

; status: the bottom row: a message, -- INSERT --, or the file's name and
; its lines; the line and column; VI128's name
status: jsr sl_clear
        ldx #0
        lda msgp+1
        beq @nomsg
        ld16 p, msgp
        jsr sl_asc
        jmp @ruler
@nomsg: lda insmode
        beq @name
        ldi16 p, m_insert
        lda rmode
        beq :+
        ldi16 p, m_replace
:
        jsr sl_asc
        jmp @ruler
@name:  lda flen
        bne :+
        ldi16 p, m_noname
        jsr sl_asc
        jmp @dirty
:       lda #'"'
        sta sline,x
        inx
        ldy #0
:       lda fname,y
        jsr pet2scr
        sta sline,x
        inx
        iny
        cpy flen
        bne :-
        lda #'"'
        sta sline,x
        inx
@dirty: lda dirty
        beq :+
        ldi16 p, m_plus
        jsr sl_asc
:       inx
        ld16 n, nlines
        jsr sl_num
        ldi16 p, m_lines
        jsr sl_asc
        lda ascii
        beq @ruler
        ldi16 p, m_ascii
        jsr sl_asc
@ruler: ldx #56
        ld16 n, cl
        inc16 n
        jsr sl_num
        lda #','
        sta sline,x
        inx
        jsr getcol
        sta n
        lda #0
        sta n+1
        inc16 n
        jsr sl_num
        ldx #69
        ldi16 p, m_title
        jsr sl_asc
sl_show:
        lda #ROWS
        jsr rowaddr
        jsr vdc_addr
        ldx #0
:       lda sline,x
        jsr vdc_put
        inx
        cpx #80
        bne :-
        rts

sl_clear:
        ldx #79
        lda #' '
:       sta sline,x
        dex
        bpl :-
        rts

; sl_asc: the ASCII text at p (to a 0) into sline from X on
sl_asc: ldy #0
@l:     lda (p),y
        beq @r
        cpx #80
        bcs @r
        jsr asc2scr
        sta sline,x
        inx
        iny
        bne @l
@r:     rts

; sl_num: n in decimal into sline from X on
sl_num: stx sl_x
        jsr dec5
        txa
        tay
        ldx sl_x
:       lda dbuf,y
        sta sline,x
        inx
        iny
        cpy #5
        bne :-
        rts

; msg_set: the message A (low) Y (high), until the next key
msg_set:
        sta msgp
        sty msgp+1
        rts

; ===========================================================================
; Keys

; getkey: A = the next key: one pushed (push1), one of the change being
; repeated, else from the keyboard (kept for the repeat while recording)
getkey: ldx pn
        beq @rp
        dec pn
        lda pkey
        rts
@rp:    lda replay
        beq @kb
        ldx rpi
        lda dot,x
        inx
        stx rpi
        cpx dot_len
        bcc :+
        ldx #0
        stx replay
:       rts
@kb:    jsr GETIN
        beq @kb
        ldx rec_on
        beq @r
        ldx rec_len
        cpx #DOT_MAX
        bcs @ov
        sta rec,x
        inc rec_len
        rts
@ov:    ldx #1
        stx rec_bad
@r:     rts

; push1: A the next key getkey gives
push1:  sta pkey
        lda #1
        sta pn
        rts

; rec_start: the keys of a command recorded (not while one is repeated)
rec_start:
        lda #0
        sta rec_len
        sta rec_bad
        sta rec_on
        lda replay
        bne :+
        inc rec_on
:       rts

; rec_done: a change ended: its keys are the ones . repeats
rec_done:
        lda rec_on
        beq @r
        lda rec_bad
        bne @x
        ldx rec_len
        stx dot_len
        beq @x
        dex
:       lda rec,x
        sta dot,x
        dex
        bpl :-
@x:     lda #0
        sta rec_on
@r:     rts

; ===========================================================================
; Command mode

cmd_loop:
        ldx sp_save             ; (any command may jump back here)
        txs
        jsr show
        lda #0
        sta chg
        sta rmode
        jsr rec_start
        jsr read_count
        jsr dispatch
        lda insmode             ; (an aborted insert: closed)
        beq :+
        jsr ins_end
:       jsr norm
        lda chg
        beq :+
        jsr rec_done
:       lda #0
        sta rec_on
        jmp cmd_loop

; read_count: a count (count, hascount; 1 when none), A = the key after it
read_count:
        lda #0
        sta count
        sta count+1
        sta hascount
@k:     jsr getkey
        ldx #0
        stx msgp+1
        cmp #'0'
        bcc @done
        cmp #'9'+1
        bcs @done
        cmp #'0'
        bne @dig
        ldx hascount
        beq @done
@dig:   and #$0F
        pha
        asl count               ; count * 10 + the digit
        rol count+1
        ld16 t, count
        asl count
        rol count+1
        asl count
        rol count+1
        add16 count, count, t
        pla
        clc
        adc count
        sta count
        bcc :+
        inc count+1
:       lda #1
        sta hascount
        jmp @k
@done:  ldx hascount
        bne :+
        ldx #1
        stx count
        dex
        stx count+1
:       rts

; dispatch: the command A, or a motion
dispatch:
        sta key
        ldx #0
@l:     lda ctab,x
        beq @mot
        cmp key
        beq @go
        inx
        bne @l
@go:    txa
        asl a
        tax
        lda cjmp+1,x
        pha
        lda cjmp,x
        pha
        lda key
        rts
@mot:   lda key
        jsr find_motion
        bcs :+
        jmp run_motion
:       rts

; find_motion: X = A's place in the motions, carry clear; set when none
find_motion:
        ldx #0
@l:     ldy mkeys,x
        beq @no
        cmp mkeys,x
        beq @y
        inx
        bne @l
@no:    sec
        rts
@y:     clc
        rts

; run_motion: motion X (count): cp, ls, cl moved; carry set: none
run_motion:
        lda mjmp_lo,x
        sta mvec
        lda mjmp_hi,x
        sta mvec+1
        jmp (mvec)

save_cur:
        ldx #6
:       lda cp,x
        sta cp0,x
        dex
        bpl :-
        rts
rest_cur:
        ldx #6
:       lda cp0,x
        sta cp,x
        dex
        bpl :-
        rts

; cnt8: A = X = the count, 255 at most
cnt8:   lda count+1
        beq :+
        lda #255
        tax
        rts
:       lda count
        tax
        rts

; ---- motions --------------------------------------------------------------

mv_left:
        jsr cnt8
@l:     jsr cp_at_ls
        beq @d
        dec16 cp
        dex
        bne @l
@d:     jsr getcol
        sta want
        clc
        rts

mv_right:
        jsr cnt8
@l:     ld16 p, cp
        ldy #0
        lda (p),y
        cmp #CR
        beq @d
        iny
        lda (p),y
        cmp #CR
        beq @d
        jsr getcol
        cmp #255
        beq @d
        inc16 cp
        dex
        bne @l
@d:     jsr getcol
        sta want
        clc
        rts

mv_down:
        ld16 t, count
@l:     lda t
        ora t+1
        beq @d
        jsr is_last
        bcs @d
        ld16 ls, p
        inc16 cl
        dec16 t
        jmp @l
@d:     jmp setcol

mv_up:  ld16 t, count
@l:     lda t
        ora t+1
        beq setcol
        lda ls
        cmp #<tbeg
        bne :+
        lda ls+1
        cmp #>tbeg
        beq setcol
:       ld16 p, ls
        jsr prevline
        ld16 ls, p
        dec16 cl
        dec16 t
        jmp @l
; setcol: cp on the line at the wanted column (or its end)
setcol: ld16 p, ls
        ldx want
        ldy #0
@l:     cpx #0
        beq @d
        lda (p),y
        cmp #CR
        beq @d
        inc16 p
        dex
        jmp @l
@d:     ld16 cp, p
        jsr norm
        clc
        rts

mv_bol: ld16 cp, ls
        lda #0
        sta want
        clc
        rts

mv_fnb: jsr first_nb
        jsr getcol
        sta want
        clc
        rts

mv_eol: dec16 count
        lda count
        ora count+1
        beq :+
        jsr mv_down
:       jsr le_of_cp
        ld16 cp, p
        lda #$FF
        sta want
        clc
        rts

mv_nextl:
        jsr mv_down
        jmp mv_fnb
mv_prevl:
        jsr mv_up
        jmp mv_fnb

mv_goto:
        lda hascount
        beq :+
        sub16 n, count, one
        jmp @g
:       sub16 n, nlines, one
@g:     jsr goto_line
        jmp mv_fnb

mv_g:   jsr getkey
        cmp #LC('g')
        beq :+
        sec
        rts
:       sub16 n, count, one
        jsr goto_line
        jmp mv_fnb

mv_H:   add16 n, topln, count
        dec16 n
        jsr goto_line
        jmp mv_fnb
mv_L:   jsr rows_used           ; the screen's last line, the count up
        clc
        adc topln
        sta n
        lda topln+1
        adc #0
        sta n+1
        sub16 n, n, count
        cmp16 n, topln          ; (a count past the screen: its top)
        bcs :+
        ld16 n, topln
:       jsr goto_line
        jmp mv_fnb
; rows_used: A = the rows with text (24 at most)
rows_used:
        sub16 n, nlines, topln
        lda n+1
        bne :+
        lda n
        cmp #ROWS
        bcc :++
:       lda #ROWS
:       rts
mv_M:   jsr rows_used
        sec
        sbc #1
        lsr a
        clc
        adc topln
        sta n
        lda topln+1
        adc #0
        sta n+1
        jsr goto_line
        jmp mv_fnb

; cls: A's class for the word motions: 0 blank, 1 a letter or digit, 2 other
cls:    cmp #' '
        beq @b
        cmp #CR
        beq @b
        cmp #$A0
        beq @b
        cmp #'0'
        bcc @p
        cmp #'9'+1
        bcc @w
        cmp #$41
        bcc @p
        cmp #$5B
        bcc @w
        cmp #$C1
        bcc @p
        cmp #$DB
        bcc @w
@p:     lda #2
        rts
@w:     lda #1
        rts
@b:     lda #0
        rts

; p_back: p one back (carry set at the text's start); a CR passed: cl - 1
p_back: lda p
        cmp #<tbeg
        bne :+
        lda p+1
        cmp #>tbeg
        bne :+
        sec
        rts
:       dec16 p
        ldy #0
        lda (p),y
        cmp #CR
        bne :+
        dec16 cl
:       clc
        rts

; p_empty: p on a CR: Z set when its line is empty
p_empty:
        lda p
        cmp #<tbeg
        bne :+
        lda p+1
        cmp #>tbeg
        beq @r
:       ld16 q, p
        dec16 q
        ldy #0
        lda (q),y
        cmp #CR
@r:     rts

; p_fwd_cr: p on a CR: on to the next line (cl + 1, ls); carry set when it
; is the last line's (p stays)
p_fwd_cr:
        ld16 q, p
        inc16 q
        cmp16 q, tend
        bcs @r
        ld16 p, q
        ld16 ls, p
        inc16 cl
        clc
@r:     rts

mv_w:   ld16 t, count
@n:     lda t
        ora t+1
        beq @d
        ld16 p, cp
        ldy #0
        lda (p),y
        jsr cls
        sta wc
        beq @bl
@same:  inc16 p
        lda (p),y
        jsr cls
        cmp wc
        beq @same
@bl:    lda (p),y
        cmp #CR
        bne @nc
        jsr p_fwd_cr
        bcs @stop
        ldy #0
        lda (p),y
        cmp #CR                 ; an empty line is a word
        beq @stop
        bne @bl
@nc:    cmp #' '
        bne @stop
        inc16 p
        jmp @bl
@stop:  ld16 cp, p
        dec16 t
        jmp @n
@d:     jsr getcol
        sta want
        clc
        rts

mv_b:   ld16 t, count
@n:     lda t
        ora t+1
        bne *+5
        jmp @d
        ld16 p, cp
        jsr p_back
        bcs @stop
@sk:    ldy #0
        lda (p),y
        cmp #CR
        bne @nc
        jsr p_empty
        beq @stop
        jsr p_back
        bcs @stop
        jmp @sk
@nc:    jsr cls
        bne @word
        jsr p_back
        bcs @stop
        jmp @sk
@word:  sta wc
@wl:    lda p
        cmp #<tbeg
        bne :+
        lda p+1
        cmp #>tbeg
        beq @stop
:       ld16 q, p
        dec16 q
        ldy #0
        lda (q),y
        jsr cls
        cmp wc
        bne @stop
        ld16 p, q
        jmp @wl
@stop:  ld16 cp, p
        jsr linestart
        ld16 ls, p
        dec16 t
        jmp @n
@d:     jsr getcol
        sta want
        clc
        rts

mv_e:   ld16 t, count
@n:     lda t
        ora t+1
        beq @d
        ld16 p, cp
        ldy #0
        lda (p),y
        cmp #CR
        beq @sk
        inc16 p
@sk:    ldy #0
        lda (p),y
        cmp #CR
        bne @nc
        jsr p_fwd_cr
        bcs @stop
        jmp @sk
@nc:    jsr cls
        bne @word
        inc16 p
        jmp @sk
@word:  sta wc
@wl:    ld16 q, p
        inc16 q
        ldy #0
        lda (q),y
        jsr cls
        cmp wc
        bne @stop
        ld16 p, q
        jmp @wl
@stop:  ld16 cp, p
        dec16 t
        jmp @n
@d:     jsr getcol
        sta want
        clc
        rts

; ---- f F t T ; , -----------------------------------------------------------

mv_f:   lda #0
        beq mv_ft
mv_Fb:  lda #1
        bne mv_ft
mv_t:   lda #2
        bne mv_ft
mv_Tb:  lda #3
mv_ft:  pha
        jsr getkey
        cmp #K_ESC
        beq @no
        cmp #K_STOP
        beq @no
        sta fch
        pla
        sta ftyp
        jmp ft_do
@no:    pla
        sec
        rts
mv_semi:
        lda ftyp
        bpl ft_do
        sec
        rts
mv_comma:
        lda ftyp
        bpl :+
        sec
        rts
:       eor #1                  ; the other way
; ft_do: the count-th fch on the line, A the kind (f F t T): carry set
; when it is not there (nothing moved)
ft_do:  sta fcur
        tax
        lda ft_kinds,x
        sta mk_over
        ld16 p, cp
        ldx count               ; (255 at most)
        lda count+1
        beq :+
        ldx #255
:       lda fcur
        lsr a
        bcs @back
        ldy #0                  ; (an empty line: none)
        lda (p),y
        cmp #CR
        beq @no
@fl:    ld16 q, p               ; on: the next fch before the CR
        ldy #0
@fn:    inc16 q
        lda (q),y
        cmp #CR
        beq @no
        cmp fch
        bne @fn
        ld16 p, q
        dex
        bne @fl
        lda fcur
        cmp #2
        bne @ok
        dec16 p                 ; t: just before it
        jmp @ok
@back:  lda p                   ; back: the one before, after the line's start
        cmp ls
        bne :+
        lda p+1
        cmp ls+1
        beq @no
:       dec16 p
        ldy #0
        lda (p),y
        cmp fch
        bne @back
        dex
        bne @back
        lda fcur
        cmp #3
        bne @ok
        inc16 p                 ; T: just after it
@ok:    ld16 cp, p
        jsr getcol
        sta want
        clc
        rts
@no:    sec
        rts

; ---- page and screen ------------------------------------------------------

cmd_ctrlf:
        add16 n, topln, page
        cmp16 n, nlines
        bcc :+
        sub16 n, nlines, one
:       jsr goto_line
        ld16 top, ls
        ld16 topln, cl
        lda #1
        sta redraw
        jmp mv_fnb

cmd_ctrlb:
        sub16 n, topln, page
        bcs :+
        lda #0
        sta n
        sta n+1
:       jsr goto_line
        ld16 top, ls
        ld16 topln, cl
        clc
        lda topln
        adc #ROWS-1
        sta n
        lda topln+1
        adc #0
        sta n+1
        jsr goto_line
        lda #1
        sta redraw
        jmp mv_fnb

; ---- operators -------------------------------------------------------------

cmd_D:  lda #'$'
        jsr push1
        lda #LC('d')
        jmp op
cmd_C:  lda #'$'
        jsr push1
        lda #LC('c')
        jmp op
cmd_Y:  lda #LC('y')
        jsr push1
        lda #LC('y')
        jmp op
cmd_S:  lda #LC('c')
        jsr push1
        lda #LC('c')
        jmp op
cmd_X:  lda #LC('h')
        jsr push1
        lda #LC('d')
        ; (on)
; op: d, c or y (A) with the motion that follows (dd cc yy: lines)
op:     sta opk
        jsr getkey
        cmp #'1'
        bcc @nk
        cmp #'9'+1
        bcs @nk
        pha                     ; a count after the operator: it counts
        lda #0
        sta count
        sta count+1
        pla
        jsr push1
        jsr read_count
@nk:    sta key
        jsr save_cur
        lda key
        cmp opk
        bne @mot
        lda #2
        sta op_kind
        dec16 count
        lda count
        ora count+1
        beq :+
        jsr mv_down
:       jmp @lw
@mot:   lda opk                 ; cw: as ce (on a word)
        cmp #LC('c')
        bne @m2
        lda key
        cmp #LC('w')
        bne @m2
        ld16 p, cp
        ldy #0
        lda (p),y
        jsr cls
        beq @m2
        lda #LC('e')
        sta key
@m2:    lda key
        jsr find_motion
        bcs @cancel
        lda mkind,x
        sta op_kind
        lda #$FF
        sta mk_over
        jsr run_motion
        bcs @cancel
        lda mk_over             ; (; and , : the kind of the f t they repeat)
        bmi :+
        sta op_kind
:       lda opk                 ; (> <: lines)
        cmp #'>'
        beq :+
        cmp #'<'
        bne :++
:       lda #2
        sta op_kind
:
        ld16 cl1, cl
        lda op_kind
        cmp #2
        bne *+5
        jmp @lw
        cmp16 cp, cp0
        bcs @fw
        ld16 op_a, cp
        ld16 op_b, cp0
        jmp @cw
@cancel:
        jsr rest_cur
        rts
@fw:    ld16 op_a, cp0
        ld16 op_b, cp
@cw:    lda op_kind
        beq @ex
        ld16 p, op_b            ; inclusive: its last character too
        ldy #0
        lda (p),y
        cmp #CR
        beq @ex
        inc16 op_b
@ex:    lda key                 ; dw: not past the line's end
        cmp #LC('w')
        bne @rng
        lda cl
        cmp cl0
        bne @wl
        lda cl+1
        cmp cl0+1
        beq @rng
@wl:    ld16 p, cp0
        jsr lineend
        ld16 op_b, p
        ld16 cl1, cl0
@rng:   sub16 op_len, op_b, op_a
        lda #0
        sta op_lw
        jmp @do
@lw:    cmp16 ls, ls0
        bcs :+
        ld16 op_a, ls
        ld16 p, ls0
        ld16 op_cl, cl
        jmp @l2
:       ld16 op_a, ls0
        ld16 p, ls
        ld16 op_cl, cl0
@l2:    jsr nextline
        ld16 op_b, p
        sub16 op_len, op_b, op_a
        lda #1
        sta op_lw
@do:    jsr rest_cur
        lda opk
        cmp #LC('y')
        bne :+
        jmp op_y
:       cmp #'>'
        beq @sh
        cmp #'<'
        bne :+
@sh:    jmp op_shift
:       cmp #LC('c')
        bne :+
        jmp op_c
:       lda op_len
        ora op_len+1
        bne :+
        rts
:       jsr do_delete
        bcc :+
        rts
:       lda op_lw
        beq op_curc
op_dl:  ld16 ls, op_a           ; lines: the cursor on the line after them
        ld16 cl, op_cl
        cmp16 ls, tend
        bcc :+
        ld16 p, ls
        jsr prevline
        ld16 ls, p
        dec16 cl
:       jmp first_nb
; op_curc: the cursor at op_a (charwise), its line and number
op_curc:
        lda op_a
        cmp cp0
        bne :+
        lda op_a+1
        cmp cp0+1
        beq :++
:       ld16 cl, cl1
:       ld16 cp, op_a
        ld16 p, cp
        jsr linestart
        ld16 ls, p
        rts

op_y:   ld16 yk_p, op_a
        ld16 yk_len, op_len
        lda op_lw
        jsr yank_set
        lda op_lw
        beq op_curc
        lda op_a
        cmp ls0
        bne :+
        lda op_a+1
        cmp ls0+1
        beq @r
:       ld16 ls, op_a
        ld16 cl, op_cl
        jmp first_nb
@r:     rts

op_c:   lda op_lw
        beq @ch
        lda op_len              ; lines: their last CR kept
        ora op_len+1
        beq :+
        dec16 op_len
:       lda #0
        sta op_lw
        jsr do_delete
        bcc :+
        rts
:       ld16 ls, op_a
        ld16 cl, op_cl
        ld16 cp, op_a
        jmp @ins
@ch:    jsr do_delete
        bcc :+
        rts
:       jsr op_curc
@ins:   lda #1
        sta ins_cont
        jmp ins_begin

; do_delete: [op_a, op_a + op_len) yanked (op_lw) and deleted; all of the
; text: one empty line left
do_delete:
        jsr undo_drop
        ld16 yk_p, op_a
        ld16 yk_len, op_len
        lda op_lw
        jsr yank_set
        ld16 chg_p, op_a
        ld16 chg_d, op_len
        lda #0
        sta chg_rlen+1
        sta chg_rn+1
        sta chg_rlen
        sta chg_rn
        add16 t, op_a, op_len
        lda op_a
        cmp #<tbeg
        bne @go
        lda op_a+1
        cmp #>tbeg
        bne @go
        lda t
        cmp tend
        bne @go
        lda t+1
        cmp tend+1
        bne @go
        ldi16 chg_src, c_cr
        lda #1
        sta chg_rlen
        sta chg_rn
@go:    jmp change

; op_shift: > < on the lines [op_a, op_a + op_len): sw spaces put in or
; taken out (not on empty lines), one change
op_shift:
        ld16 s_from, op_a
        ld16 s_len, op_len
        add16 s_end, op_a, op_len
        jsr undo_drop
        sub16 s_lim, ylo, s_len
        ld16 q, tend
        ld16 p, op_a
@ln:    cmp16 p, s_end
        bcs @built
        ldy #0
        lda (p),y
        cmp #CR
        beq @cp
        lda opk
        cmp #'>'
        bne @left
        ldx sw
:       lda #' '
        jsr s_put
        dex
        bne :-
        beq @cp
@left:  ldx sw
:       ldy #0
        lda (p),y
        cmp #' '
        bne @cp
        inc16 p
        dex
        bne :-
@cp:    ldy #0                  ; the line, its CR too
        lda (p),y
        pha
        jsr s_put
        inc16 p
        pla
        cmp #CR
        bne @cp
        beq @ln
@built: jsr s_commit
        bcs @r
        ld16 ls, op_a
        ld16 cl, op_cl
        jmp first_nb
@r:     rts

; ---- marks, %, * # ---------------------------------------------------------

; mk_clear: no marks (a new text)
mk_clear:
        lda #0
        ldx #2*26-1
:       sta marks,x
        dex
        bpl :-
        rts

; mk_fix: the marks after a change at mk_at of mk_old bytes into mk_new:
; after it: moved with the text; in the old text past the new: at its end
mk_fix: ldx #0
@l:     lda marks+1,x
        beq @nx
        sta t+1
        lda marks,x
        sta t
        add16 q, mk_at, mk_old
        cmp16 t, q
        bcc @in
        clc
        lda t
        adc mk_new
        sta t
        lda t+1
        adc mk_new+1
        sta t+1
        sec
        lda t
        sbc mk_old
        sta marks,x
        lda t+1
        sbc mk_old+1
        sta marks+1,x
        jmp @nx
@in:    add16 q, mk_at, mk_new
        cmp16 t, q
        bcc @nx
        lda q
        sta marks,x
        lda q+1
        sta marks+1,x
@nx:    inx
        inx
        cpx #2*26
        bne @l
        rts

; mk_idx: X = the mark A's place (a-z), carry set when A is not one
mk_idx: sec
        sbc #LC('a')
        cmp #26
        bcs @r
        asl a
        tax
        clc
@r:     rts

cmd_m:  jsr getkey
        jsr mk_idx
        bcs :+
        lda cp
        sta marks,x
        lda cp+1
        sta marks+1,x
:       rts

; 'a: the mark's line; `a (SHIFT-*): its place
mv_mk_l:
        lda #0
        beq mv_mk
mv_mk_c:
        lda #1
mv_mk:  pha
        jsr getkey
        jsr mk_idx
        bcs @no
        lda marks+1,x
        beq @no
        sta cp+1
        lda marks,x
        sta cp
        cmp16 cp, tend
        bcc :+
        ld16 cp, tend
        dec16 cp
:       jsr locate
        pla
        bne :+
        jmp mv_fnb
:       jsr norm
        jsr getcol
        sta want
        clc
        rts
@no:    pla
        sec
        rts

; mv_pct: %: the bracket matching the one under the cursor (or the line's
; next one): ( ) [ ] { }
mv_pct: ld16 p, cp
@f:     ldy #0
        lda (p),y
        cmp #CR
        beq @no
        ldx #5
:       cmp br_ch,x
        beq @got
        dex
        bpl :-
        inc16 p
        jmp @f
@got:   sta pc_c
        lda br_mt,x
        sta pc_m
        lda #1
        sta pc_d
        txa
        and #1
        bne @bk
@fl:    inc16 p
        cmp16 p, tend
        bcs @no
        jsr @t
        bne @fl
        beq @ok
@bk:    lda p
        cmp #<tbeg
        bne :+
        lda p+1
        cmp #>tbeg
        beq @no
:       dec16 p
        jsr @t
        bne @bk
@ok:    ld16 cp, p
        jsr locate
        jsr getcol
        sta want
        clc
        rts
@no:    sec
        rts
@t:     ldy #0                  ; Z set: the match
        lda (p),y
        cmp pc_c
        bne :+
        inc pc_d
:       cmp pc_m
        bne :+
        dec pc_d
:       rts

; * #: the word under the cursor searched for on, back (plain text: in
; longer words too)
cmd_star:
        lda #0
        beq star
cmd_hash:
        lda #1
star:   sta sdir
        ld16 p, cp
        ldy #0
        lda (p),y
        jsr cls
        cmp #1
        bne @r
@b:     lda p                   ; its start
        cmp ls
        bne :+
        lda p+1
        cmp ls+1
        beq @s
:       ld16 q, p
        dec16 q
        ldy #0
        lda (q),y
        jsr cls
        cmp #1
        bne @s
        ld16 p, q
        jmp @b
@s:     ld16 cp, p
        ldy #0
@c:     lda (p),y
        sta spat,y
        jsr cls
        cmp #1
        bne @e
        iny
        cpy #LINE_MAX
        bcc @c
@e:     sty slen
        lda sdir
        sta sd_cur
        jmp do_search
@r:     rts

; CTRL-D, CTRL-U: the cursor and the screen half a page on, back
cmd_ctrld:
        ldi16 count, HALF
        jsr mv_down
        jsr save_cur
        add16 n, topln, c_half
        cmp16 n, nlines
        bcc :+
        sub16 n, nlines, one
:       jmp ctrl_du
cmd_ctrlu:
        ldi16 count, HALF
        jsr mv_up
        jsr save_cur
        sub16 n, topln, c_half
        bcs ctrl_du
        lda #0
        sta n
        sta n+1
ctrl_du:
        jsr goto_line
        ld16 top, ls
        ld16 topln, cl
        jsr rest_cur
        lda #1
        sta redraw
        jmp mv_fnb

; ---- simple edits ----------------------------------------------------------

cmd_x:  ld16 p, cp
        ldy #0
        lda (p),y
        cmp #CR
        bne :+
        rts
:       jsr le_of_cp
        sub16 op_len, p, cp
        cmp16 count, op_len
        bcs :+
        ld16 op_len, count
:       ld16 op_a, cp
        lda #0
        sta op_lw
        jmp do_delete

cmd_r:  jsr getkey
        cmp #$20
        bcs *+5
        jmp @r
        cmp #$80
        bcc :+
        cmp #$A0
        bcc @r
:       sta rch
        jsr le_of_cp
        sub16 t, p, cp
        cmp16 t, count
        bcc @r
        ld16 chg_p, cp
        ld16 chg_d, count
        ld16 chg_rn, count
        ldi16 chg_src, rch
        ldi16 chg_rlen, 1
        jsr change
        bcs @r
        add16 cp, cp, count
        dec16 cp
@r:     rts

; ~: the letters from the cursor on (a count; to the line's end at most) in
; the other case: $41-$5A and $C1-$DA; the cursor after them. TILDE_MAX at most
; at a time
cmd_tilde:
        jsr le_of_cp
        sub16 t, p, cp          ; the characters there are
        lda t
        ora t+1
        bne *+5
        jmp @r                  ; (an empty line, its end)
        cmp16 count, t
        bcc :+
        ld16 count, t
:       lda count+1
        bne @max
        lda count
        cmp #TILDE_MAX+1
        bcc :+
@max:   lda #TILDE_MAX
        sta count
        lda #0
        sta count+1
:       ld16 p, cp
        ldy #0
@c:     lda (p),y
        tax
        and #$7F
        cmp #$41
        bcc @p
        cmp #$5B
        bcs @p
        txa
        eor #$80
        tax
@p:     txa
        sta tilde_b,y
        iny
        cpy count
        bne @c
        ld16 chg_p, cp
        ld16 chg_d, count
        ld16 chg_rlen, count
        ldi16 chg_src, tilde_b
        lda #1
        sta chg_rn
        lda #0
        sta chg_rn+1
        jsr change
        bcs @r
        add16 cp, cp, count
        jsr le_of_cp            ; (past the line's last: on it)
        lda p
        cmp cp
        bne @r
        lda p+1
        cmp cp+1
        bne @r
        dec16 cp
@r:     rts

cmd_J:  dec16 count             ; joins: the count - 1, at least 1
        lda count
        ora count+1
        bne @l
        inc count
@l:     jsr is_last
        bcc *+5
        jmp @r
        ld16 chg_p, p           ; the CR, and the next line's spaces
        dec16 chg_p
        ldy #0
:       lda (p),y
        cmp #' '
        bne :+
        inc16 p
        jmp :-
:       sub16 chg_d, p, chg_p
        ldi16 chg_src, c_sp
        ldy #0
        lda (p),y
        cmp #CR
        beq @nos
        lda chg_p
        cmp ls
        bne @sp
        lda chg_p+1
        cmp ls+1
        bne @sp
@nos:   lda #0
        beq :+
@sp:    lda #1
:       sta chg_rlen
        sta chg_rn
        lda #0
        sta chg_rlen+1
        sta chg_rn+1
        jsr change
        bcs @r
        ld16 cp, chg_p
        dec16 count
        lda count
        ora count+1
        beq *+5
        jmp @l
@r:     rts

cmd_p:  lda #0
        beq put
cmd_P:  lda #1
put:    sta pbefore
        lda ylen
        ora ylen+1
        bne :+
        rts
:       ld16 chg_src, ylo
        ld16 chg_rlen, ylen
        ld16 chg_rn, count
        lda #0
        sta chg_d
        sta chg_d+1
        lda ylw
        beq @ch
        ld16 chg_p, ls
        lda pbefore
        bne :+
        jsr le_of_cp
        inc16 p
        ld16 chg_p, p
:       jsr change
        bcs @r
        lda pbefore
        bne :+
        inc16 cl
:       ld16 ls, chg_p
        jmp first_nb
@ch:    ld16 chg_p, cp
        lda pbefore
        bne :+
        ld16 p, cp
        ldy #0
        lda (p),y
        cmp #CR
        beq :+
        inc16 chg_p
:       jsr change
        bcs @r
        add16 cp, chg_p, chg_i
        dec16 cp
        lda ycr
        ora ycr+1
        beq @r
        jmp locate
@r:     rts

cmd_u:  jsr do_undo
        lda #0
        sta chg
        rts

cmd_dot:
        lda dot_len
        beq :+
        lda #1
        sta replay
        lda #0
        sta rpi
:       rts

cmd_Z:  jsr getkey
        ldx #0
        stx hasr
        cmp #UC('Q')
        bne :+
        inx
        stx bang
        jmp ex_q
:       cmp #UC('Z')
        beq :+
        rts
:       stx bang
        jmp ex_x

; ===========================================================================
; Insert mode

ic_set: jsr cnt8                ; (3ix: the text 3 times)
        sta icount
        rts
cmd_R:  lda #1                  ; R: typed over
        sta rmode
        jmp ins_begin
cmd_i:  jsr ic_set
        jmp ins_begin
cmd_a:  jsr ic_set
        ld16 p, cp
        ldy #0
        lda (p),y
        cmp #CR
        beq :+
        inc16 cp
:       jmp ins_begin
cmd_I:  jsr ic_set
        jsr first_nb
        jmp ins_begin
cmd_A:  jsr ic_set
        jsr le_of_cp
        ld16 cp, p
        jmp ins_begin
cmd_o:  jsr ic_set
        jsr le_of_cp
        ld16 cp, p
        jsr ins_open
        lda #CR
        jsr gput
        inc16 cl
        ld16 ls, gap_lo
        inc16 nlines
        jmp ins_loop
cmd_O:  jsr ic_set
        ld16 cp, ls
        jsr ins_open
        dec16 gap_hi
        ld16 p, gap_hi
        lda #CR
        ldy #0
        sta (p),y
        lda #1
        sta ins_extra
        sta dirty
        inc16 nlines
        jmp ins_loop

; ins_begin: insert mode at cp (ins_cont: after a change that is part of
; this one, cw cc C)
ins_begin:
        jsr ins_open
        jmp ins_loop

ins_open:
        lda ins_cont
        bne :+
        jsr undo_drop
        lda #1
        sta u_ok
        ld16 u_pos, cp
        lda #0
        sta u_dlen
        sta u_dlen+1
        sta u_ilen
        sta u_ilen+1
:       lda #0
        sta ins_cont
        sta ins_extra
        sta rsp
        ld16 ins_start, cp
        jsr gap_open
        lda #1
        sta insmode
        sta redraw
        sta chg
        rts

; gput: A into the gap
gput:   tax
        ld16 p, gap_lo
        txa
        ldy #0
        sta (p),y
        inc16 gap_lo
        lda #1
        sta dirty
        rts

ins_loop:
        ld16 cp, gap_lo
        jsr show
        jsr getkey
        cmp #K_ESC
        bne *+5
        jmp @esc
        cmp #K_LARR
        bne *+5
        jmp @esc
        cmp #K_STOP
        bne *+5
        jmp @esc
        cmp #CR
        beq @cr
        cmp #K_DEL
        bne *+5
        jmp @del
        cmp #K_UP
        bne *+5
        jmp @arrow
        cmp #K_DOWN
        bne *+5
        jmp @arrow
        cmp #K_LEFT
        bne *+5
        jmp @arrow
        cmp #K_RIGHT
        bne *+5
        jmp @arrow
        cmp #$20
        bcc ins_loop
        cmp #$80
        bcc @put
        cmp #$A0
        bcc ins_loop
@put:   pha
        jsr getcol
        cmp #255
        bcs @no
        lda rmode
        beq @in
        jsr r_take              ; R: the letter under it out
        bcc @pp
@in:    jsr gap_room
        beq @no
        lda rmode
        beq @pp
        lda #CR                 ; (R past the line's end: none taken)
        jsr r_push
@pp:    pla
        jsr gput
        lda #1
        sta redraw1
        jmp ins_loop
@no:    pla
        jmp ins_loop
@cr:    jsr gap_room
        bne :+
        jmp ins_loop
:       lda rmode
        beq :+
        lda #CR
        jsr r_push
:       lda #CR
        jsr gput
        inc16 cl
        ld16 ls, gap_lo
        inc16 nlines
        lda #1
        sta redraw
        jmp ins_loop
@del:   cmp16 ins_start, gap_lo
        bcc *+5
        jmp ins_loop
        dec16 gap_lo
        lda rmode
        beq :+
        jsr r_back
:       ld16 p, gap_lo
        ldy #0
        lda (p),y
        cmp #CR
        bne :+
        dec16 cl
        dec16 nlines
        ld16 p, gap_lo
        jsr linestart
        ld16 ls, p
        lda #1
        sta redraw
:       lda #1
        sta redraw1
        jmp ins_loop
@esc:   jsr ins_rep
        lda icount
        pha
        jsr ins_end
        pla
        cmp #2
        bcc :+
        jsr locate
:       jsr cp_at_ls
        beq :+
        dec16 cp
:       jsr norm
        jsr rec_done
        jmp cmd_loop
@arrow: sta key                 ; the insert ends, the cursor moves, a new
        jsr ins_end             ;  one starts (repeated as "i" and its text)
        lda rec_len
        beq :+
        dec rec_len
:       jsr rec_done
        jsr rec_start
        lda #LC('i')
        ldx rec_on
        beq :+
        sta rec
        inc rec_len
:       ldi16 count, 1
        lda key
        jsr find_motion
        jsr run_motion
        jsr norm
        jmp ins_begin

; gap_room: Z set when the gap is full
gap_room:
        lda gap_lo
        cmp gap_hi
        bne :+
        lda gap_lo+1
        cmp gap_hi+1
        bne :+
        lda #<m_full
        ldy #>m_full
        jsr msg_set
        lda #0
:       rts

; ins_end: insert mode left: the gap closed, the undo counts what was typed
ins_end:
        sub16 t, gap_lo, ins_start
        clc
        lda t
        adc ins_extra
        sta t
        bcc :+
        inc t+1
:       add16 u_ilen, u_ilen, t
        ld16 cp, gap_lo
        jsr gap_close
        lda #0
        sta rk
        lda rmode
        beq @mk
        ldx #0                  ; R: the letters typed over: the undo's old
@k:     cpx rsp                 ;  text
        beq :+
        lda rstk,x
        inx
        cmp #CR
        beq @k
        inc rk
        bne @k
:       sec
        lda ylo
        sbc rk
        sta ulo
        lda ylo+1
        sbc #0
        sta ulo+1
        cmp16 ulo, tend
        bcs :+
        ld16 ulo, ylo           ; (no room: no undo)
        lda #0
        sta u_ok
        sta rk
        beq @mk
:       ld16 p, ulo
        ldx #0
        ldy #0
@c:     cpx rsp
        beq :+
        lda rstk,x
        inx
        cmp #CR
        beq @c
        sta (p),y
        iny
        bne @c
:       lda rk
        sta u_dlen
        lda #0
        sta u_dlen+1
@mk:    ld16 mk_at, ins_start
        lda rk
        sta mk_old
        lda #0
        sta mk_old+1
        ld16 mk_new, t
        jsr mk_fix
        lda #0
        sta insmode
        sta ins_extra
        sta icount
        lda #1
        sta redraw
        rts

; ins_rep: the text typed again, the count - 1 times (O: each with a CR)
ins_rep:
        ldx icount
        cpx #2
        bcs *+5
        jmp @r
        dex
        stx ic_n
        sub16 ic_len, gap_lo, ins_start
@c:     lda ins_extra
        beq :+
        jsr gap_room
        bne *+5
        jmp @r
        lda #CR
        jsr gput
        inc16 nlines
:       ld16 ic_p, ins_start
        ld16 ic_k, ic_len
@b:     lda ic_k
        ora ic_k+1
        beq @nx
        jsr gap_room
        bne *+5
        jmp @r
        ld16 q, ic_p
        ldy #0
        lda (q),y
        cmp #CR
        bne :+
        inc16 nlines
:       jsr gput
        inc16 ic_p
        dec16 ic_k
        jmp @b
@nx:    dec ic_n
        bne @c
@r:     rts

; r_push: A onto rstk (R); r_take: the letter after the gap onto it and out
; of the text, carry set when there is none (the line's end); r_back: DEL
; in R: the letter typed over back
r_push: ldx rsp
        cpx #$FF
        bcs :+
        sta rstk,x
        inc rsp
:       rts
r_take: cmp16 gap_hi, tend
        bcs @n
        ld16 p, gap_hi
        ldy #0
        lda (p),y
        cmp #CR
        beq @n
        jsr r_push
        inc16 gap_hi
        clc
        rts
@n:     sec
        rts
r_back: ldx rsp
        beq @r
        dex
        stx rsp
        lda rstk,x
        cmp #CR
        beq @r
        pha
        dec16 gap_hi
        ld16 p, gap_hi
        pla
        ldy #0
        sta (p),y
@r:     rts

; ===========================================================================
; The command line: ex commands and searches

; readline: a line typed on the bottom row after the prompt A, into lbuf
; (llen, a 0 after it); carry set when left with ESC (or DEL on nothing);
; after ':' CRSR UP and DOWN step through the last ex lines (hist)
readline:
        sta lprompt
        lda #0
        sta llen
        sta hpos
@l:     jsr sl_clear
        lda lprompt
        sta sline
        ldx #0
:       cpx llen
        beq :+
        lda lbuf,x
        jsr pet2scr
        sta sline+1,x
        inx
        bne :-
:       jsr sl_show
        lda #ROWS
        jsr rowaddr
        sec                     ; (+ 1: after the prompt)
        adc llen
        sta t
        tya
        adc #0
        sta t+1
        jsr cursor_t
        jsr getkey
        cmp #CR
        beq @ok
        ldx lprompt
        cpx #':'
        bne @nh
        cmp #K_UP
        bne :+
        ldx hpos                ; an older one
        cpx hcount
        bcs @l
        inx
        bne @hg
:       cmp #K_DOWN
        bne @nh
        ldx hpos                ; a newer one (none: empty)
        beq @l
        dex
@hg:    stx hpos
        jsr h_get
        jmp @l
@nh:    cmp #K_ESC
        beq @no
        cmp #K_STOP
        beq @no
        cmp #K_LARR
        beq @no
        cmp #K_DEL
        bne :+
        ldx llen
        beq @no
        dec llen
        jmp @l
:       cmp #$20
        bcc @l2
        cmp #$80
        bcc :+
        cmp #$A0
        bcc @l2
:       ldx llen
        cpx #LINE_MAX
        bcs @l2
        sta lbuf,x
        inc llen
@l2:    jmp @l
@ok:    ldx llen
        lda #0
        sta lbuf,x
        clc
        rts
@no:    lda #1
        sta redraw
        sec
        rts

cmd_colon:
        lda #':'
        jsr readline
        bcs ex_done
        jsr h_add
ex_go:  jsr ex_run
ex_done:
        lda #0                  ; (not repeated with .)
        sta chg
        lda #1
        sta redraw
        rts

; @: the last ex line again
cmd_at: jsr getkey
        cmp #':'
        bne :+
        ldx hcount
        beq :+
        ldx #1
        jsr h_get
        ldx llen
        lda #0
        sta lbuf,x
        beq ex_go
:       rts

; h_slot: p at the X-th last ex line (1: the last); h_get: it into lbuf
; (X 0: lbuf empty)
h_slot: stx t
        lda hhead
        sec
        sbc t
        and #HIST_N-1
        tax
        lda hist_lo,x
        sta p
        lda hist_hi,x
        sta p+1
        rts
h_get:  lda #0
        sta llen
        txa
        beq @r
        jsr h_slot
        ldy #0
        lda (p),y
        sta llen
        beq @r
:       iny
        lda (p),y
        sta lbuf-1,y
        cpy llen
        bne :-
@r:     rts

; h_add: lbuf into the ring, not when empty or the same as the last one
h_add:  ldx llen
        beq @r
        lda hcount
        beq @new
        ldx #1
        jsr h_slot
        ldy #0
        lda (p),y
        cmp llen
        bne @new
:       iny
        lda lbuf-1,y
        cmp (p),y
        bne @new
        cpy llen
        bne :-
@r:     rts
@new:   ldx hhead
        lda hist_lo,x
        sta p
        lda hist_hi,x
        sta p+1
        ldy #0
        lda llen
        sta (p),y
:       lda lbuf,y
        iny
        sta (p),y
        cpy llen
        bne :-
        lda hhead
        clc
        adc #1
        and #HIST_N-1
        sta hhead
        lda hcount
        cmp #HIST_N
        bcs :+
        inc hcount
:       rts

; ex_skip: Y past spaces in lbuf
ex_skip:
        lda lbuf,y
        cmp #' '
        bne :+
        iny
        bne ex_skip
:       rts

; ex_run: the command in lbuf: a range (n | . | $ | n,m | %), then the
; command; a range alone goes to its last line
ex_run: ldy #0
        jsr ex_skip
        lda lbuf,y
        bne :+
        rts
:       lda #0
        sta hasr
        ld16 ra, cl
        ld16 rb, cl
        lda lbuf,y
        cmp #'%'
        bne @a1
        iny
        lda #0
        sta ra
        sta ra+1
        sub16 rb, nlines, one
        inc hasr
        bne @word0
@a1:    jsr ex_addr
        bcs @word0
        ld16 ra, n
        ld16 rb, n
        inc hasr
        lda lbuf,y
        cmp #','
        bne @word0
        iny
        jsr ex_addr
        bcs @bad0
        ld16 rb, n
@word0: cmp16 rb, ra            ; (backwards: turned round)
        bcs :+
        ld16 t, ra
        ld16 ra, rb
        ld16 rb, t
:       jsr ex_skip
        lda lbuf,y
        bne @word
        lda hasr
        bne :+
        rts
:       ld16 n, rb
        jsr goto_line
        jmp first_nb
@bad0:  jmp @bad
@word:  ldx #0
@w:     lda lbuf,y
        cmp #$41
        bcc @wd
        cmp #$5B
        bcs @wd
        cpx #8
        bcs :+
        sta exw,x
        inx
:       iny
        bne @w
@wd:    stx exwl
        lda #0
        sta bang
        lda lbuf,y
        cmp #'!'
        bne :+
        inc bang
        iny
:       jsr ex_skip
        sty exarg
        ldx #0                  ; which command
@f:     lda ex_len,x
        beq @bad
        cmp exwl
        bne @nx
        ldy ex_at,x
        lda #0
        sta t
@c:     lda ex_names,y
        ldy t
        cmp exw,y
        bne @nx
        inc t
        lda t
        cmp exwl
        beq @hit
        clc
        adc ex_at,x
        tay
        jmp @c
@nx:    inx
        bne @f
@hit:   txa
        asl a
        tax
        lda ex_jmp+1,x
        pha
        lda ex_jmp,x
        pha
        rts
@bad:   lda #<m_badcmd
        ldy #>m_badcmd
        jmp msg_set

; ex_addr: an address at lbuf,y into n (0 on; past the end: the last
; line): n, . or $; carry set when there is none
ex_addr:
        lda lbuf,y
        cmp #'.'
        bne :+
        iny
        ld16 n, cl
        clc
        rts
:       cmp #'$'
        bne :+
        iny
        sub16 n, nlines, one
        clc
        rts
:       cmp #'0'
        bcs *+5
        jmp ea_no
        cmp #'9'+1
        bcc *+5
        jmp ea_no
        lda #0
        sta n
        sta n+1
@num:   lda lbuf,y
        sec
        sbc #'0'
        cmp #10
        bcs @nd
        pha
        asl n
        rol n+1
        ld16 t, n
        asl n
        rol n+1
        asl n
        rol n+1
        add16 n, n, t
        pla
        clc
        adc n
        sta n
        bcc :+
        inc n+1
:       iny
        bne @num
@nd:    lda n                   ; (line 1 is 0)
        ora n+1
        beq :+
        dec16 n
:       cmp16 n, nlines
        bcc :+
        sub16 n, nlines, one
:       clc
        rts
ea_no:  sec
        rts

; arg_name: the argument as a file name in wname (wlen); carry set: none
arg_name:
        ldy exarg
        ldx #0
@l:     lda lbuf,y
        beq @e
        cpx #NAME_MAX
        bcs @e
        sta wname,x
        inx
        iny
        bne @l
@e:     cpx #0                  ; spaces at the end left out
        beq @n
        lda wname-1,x
        cmp #' '
        bne @y
        dex
        jmp @e
@y:     stx wlen
        clc
        rts
@n:     stx wlen
        sec
        rts

; same_name: Z set when wname is the file's name
same_name:
        lda wlen
        cmp flen
        bne @r
        ldx #0
:       cpx wlen
        beq @r
        lda wname,x
        cmp fname,x
        bne @r
        inx
        bne :-
@r:     rts

; cur_name: wname = the file's name
cur_name:
        ldx flen
        stx wlen
:       dex
        bmi :+
        lda fname,x
        sta wname,x
        jmp :-
:       rts

; take_name: the file's name = wname
take_name:
        ldx wlen
        stx flen
:       dex
        bmi :+
        lda wname,x
        sta fname,x
        jmp :-
:       rts

ex_w:   lda #0
        sta sv_cur
        ldi16 w_from, tbeg
        ld16 w_to, tend
        lda hasr
        beq @all
        jsr save_cur            ; n,mw NAME: those lines only
        ld16 n, ra
        jsr goto_line
        ld16 w_from, ls
        ld16 n, rb
        jsr goto_line
        ld16 p, ls
        jsr nextline
        ld16 w_to, p
        jsr rest_cur
        jsr arg_name
        bcc :+
        lda #<m_wpart
        ldy #>m_wpart
        jsr msg_set
        sec
        rts
:       lda bang
        jmp @sv
@all:   jsr arg_name
        bcc @arg
        lda flen
        bne @cur
        lda #<m_nofile
        ldy #>m_nofile
        jsr msg_set
        sec
        rts
@arg:   lda flen
        beq @take
        jsr same_name
        beq @cur
        lda bang                ; another name: ! writes over it
        jmp @sv
@take:  jsr take_name
@cur:   jsr cur_name
        lda #1
        sta sv_cur
@sv:    jsr file_save
        bcs @r
        lda sv_cur
        beq :+
        lda #0
        sta dirty
:       clc
@r:     rts

ex_q:   lda dirty
        beq :+
        lda bang
        bne :+
        lda #<m_dirty
        ldy #>m_dirty
        jmp msg_set
:       jmp quit

ex_wq:  jsr ex_w
        bcs :+
        jmp quit
:       rts

ex_x:   lda dirty
        beq :+
        lda #0
        sta lbuf
        sta exarg
        jsr ex_w
        bcs @r
:       jmp quit
@r:     rts

ex_e:   lda dirty
        beq :+
        lda bang
        bne :+
        lda #<m_dirty
        ldy #>m_dirty
        jmp msg_set
:       jsr arg_name
        bcc :+
        lda flen
        bne @load
        lda #<m_nofile
        ldy #>m_nofile
        jmp msg_set
:       jsr take_name
@load:  jsr file_load
        jsr top_of_text
        lda #1
        sta redraw
        rts

ex_set: ldy exarg
        lda #1
        sta sv_on
        lda lbuf,y
        cmp #'N'
        bne @w
        lda lbuf+1,y
        cmp #'O'
        bne @w
        lda lbuf+2,y
        cmp #'N'
        beq :+
        cmp #'A'
        beq :+
        cmp #'I'
        bne @w
:       dec sv_on
        iny
        iny
@w:     lda lbuf,y
        cmp #'N'
        beq @nu
        cmp #'A'
        beq @asc
        cmp #'S'
        beq @sw
        cmp #'I'
        beq @ic
        lda #<m_badset
        ldy #>m_badset
        jmp msg_set
@nu:    lda sv_on
        sta nu
        lda #80
        ldx nu
        beq :+
        lda #74
:       sta width
        lda #0
        sta leftcol
        lda #1
        sta redraw
        rts
@ic:    lda sv_on               ; ic: $80
        lsr a
        ror a
        sta ic
        rts
@asc:   lda sv_on
        sta ascii
        rts
@sw:    lda lbuf+1,y            ; sw=n
        cmp #'W'
        bne @bad
        lda lbuf+2,y
        cmp #'='
        bne @bad
        iny
        iny
        iny
        lda #0
        sta t
:       lda lbuf,y
        sec
        sbc #'0'
        cmp #10
        bcs :+
        sta t+1
        lda t
        asl a
        asl a
        clc
        adc t
        asl a
        clc
        adc t+1
        sta t
        iny
        bne :-
:       lda t
        beq @bad
        cmp #41
        bcs @bad
        sta sw
        rts
@bad:   lda #<m_badset
        ldy #>m_badset
        jmp msg_set

; :n,md: the lines deleted (into the yank)
ex_d:   ld16 n, ra
        jsr goto_line
        ld16 op_a, ls
        ld16 op_cl, cl
        ld16 n, rb
        jsr goto_line
        ld16 p, ls
        jsr nextline
        sub16 op_len, p, op_a
        lda #1
        sta op_lw
        jsr do_delete
        bcc :+
        rts
:       jmp op_dl

; :r NAME: the file read in under the cursor's line, one change
ex_r:   jsr save_cur
        jsr arg_name
        bcc :+
        lda #<m_nofile
        ldy #>m_nofile
        jmp msg_set
:       lda ftype
        pha
        jsr undo_drop
        ld16 p, tend
        jsr f_load
        pla
        sta ftype
        bcs @r
        ld16 q, p
        lda q
        cmp tend
        bne :+
        lda q+1
        cmp tend+1
        beq @r
:       ld16 p, ls
        jsr nextline
        ld16 s_from, p
        lda #0
        sta s_len
        sta s_len+1
        ld16 s_lim, ylo
        jsr s_commit
        bcs @r
        ld16 ls, s_from
        inc16 cl
        jmp first_nb
@r:     rts

; ---- :s ---------------------------------------------------------------------

; ex_s: [range]s/old/new/[g]: old a pattern (match.inc); an empty one: the
; last search's, and it is the next's; & in new: the text matched, \ the next
; one itself (with REGEX's engine \1-\9: a group's). One change for the undo
ex_s:   jsr save_cur
        ldy exarg
        lda lbuf,y
        bne :+
        lda #<m_badsub
        ldy #>m_badsub
        jmp msg_set
:       sta t                   ; the delimiter
        iny
        jsr s_part
        txa
        beq :++
        sta slen
:       lda sn_pat-1,x
        sta spat-1,x
        dex
        bne :-
:       jsr s_part
        stx sn_len
        lda #0
        sta s_g
        sta s_pe+1
        lda lbuf,y
        cmp #'G'
        bne :+
        inc s_g
:       lda slen
        bne :+
        lda #<m_nopat
        ldy #>m_nopat
        jmp msg_set
:       jsr m_prep
        bcc @go
        rts
@go:    ld16 n, ra              ; the lines
        jsr goto_line
        ld16 s_from, ls
        ld16 n, rb
        jsr goto_line
        ld16 p, ls
        jsr nextline
        ld16 s_end, p
        sub16 s_len, s_end, s_from
        jsr undo_drop
        sub16 s_lim, ylo, s_len ; (the undo's room above)
        ld16 q, tend            ; the new text built after the text
        ld16 p, s_from
        ld16 s_ln, ra
        lda #0
        sta s_n
        sta s_n+1
        sta s_done
@l:     cmp16 p, s_end
        bcc :+
        jmp @built
:       lda s_done
        beq @try
        lda s_g
        bne @try
@no:    jmp @copy
@try:   jsr m_at
        bcs @no
        lda m_len
        bne @rep
        lda p                   ; (nothing, right after the last one: no)
        cmp s_pe
        bne @rep
        lda p+1
        cmp s_pe+1
        beq @copy
@rep:   ldx #0
@r:     cpx sn_len
        beq @rd
        lda sn_pat,x
        cmp #'&'
        beq @amp
.if VI_RX > 0
        cmp #'\'
        bne @lit
        inx
        cpx sn_len
        beq @rd
        lda sn_pat,x
.if VI_RX = 2
        cmp #'0'
        bcc @lit
        cmp #'9'+1
        bcs @lit
        jsr s_group
        inx
        jmp @r
.endif
.endif
@lit:   jsr s_put
        inx
        bne @r
@amp:   stx s_x
        ldx #0
:       cpx m_len
        beq @ad
        txa
        tay
        lda (p),y
        jsr s_put
        inx
        bne :-
@ad:    ldx s_x
        inx
        bne @r
@rd:    clc
        lda p
        adc m_len
        sta p
        sta s_pe
        bcc :+
        inc p+1
:       lda p+1
        sta s_pe+1
        inc16 s_n
        lda #1
        sta s_done
        ld16 s_last, s_ln
        lda m_len
        beq @copy               ; (nothing taken: on by one)
        jmp @l
@copy:  ldy #0
        lda (p),y
        jsr s_put
        ldy #0
        lda (p),y
        tax
        inc16 p
        cpx #CR
        bne :+
        lda #0
        sta s_done
        inc16 s_ln
:       jmp @l
@built: lda s_n
        ora s_n+1
        bne :+
        jsr rest_cur
        lda #<m_notfound
        ldy #>m_notfound
        jmp msg_set
:       jsr s_commit
        bcc :+
        jmp rest_cur
:       ld16 n, s_last
        jsr goto_line
        jsr first_nb
        ld16 n, s_n             ; "N substitutions"
        jsr dec5
        ldy #0
:       lda dbuf,x
        sta mbuf,y
        iny
        inx
        cpx #5
        bne :-
        ldx #0
:       lda m_subst,x
        beq :+
        sta mbuf,y
        iny
        inx
        bne :-
:       lda s_n+1               ; (one: "substitution")
        bne :+
        lda s_n
        cmp #1
        bne :+
        dey
:       lda #0
        sta mbuf,y
        lda #<mbuf
        ldy #>mbuf
        jmp msg_set

; s_commit: the new text [tend, q) in place of [s_from, s_from + s_len),
; one change: moved up under the undo's room first, so that the text's
; rest can move over where it was; carry set: not done
s_commit:
        sub16 chg_rlen, q, tend
        sub16 s_new, s_lim, chg_rlen
        sub16 t, tend, s_len
        add16 t, t, chg_rlen
        cmp16 s_new, t
        bcs :+
        jmp s_full
:       ld16 s, tend
        ld16 d, s_new
        ld16 mlen, chg_rlen
        jsr move
        ld16 chg_p, s_from
        ld16 chg_d, s_len
        ld16 chg_src, s_new
        ldi16 chg_rn, 1
        jmp change

; s_put: A to the new text at q; no room: nothing changed, said
s_put:  ldy #0
        sta (q),y
        inc16 q
        cmp16 q, s_lim
        bcs s_full
        rts
s_full: jsr rest_cur
        lda #<m_full
        ldy #>m_full
        jsr msg_set
        jmp cmd_loop

.if VI_RX = 2
; s_group: \1-\9 (A its digit): the group's text to the new one; X kept
s_group:
        and #$0F
        asl a
        tay
        stx s_x
        ld16 rxz, m_ls
        ldx rx_slot,y
        lda rx_slot+1,y
        sta m_c
        cmp #$FF
        beq @e
:       cpx m_c
        beq @e
        txa
        tay
        lda (rxz),y
        jsr s_put
        inx
        bne :-
@e:     ldx s_x
        rts
.endif

; s_part: lbuf from Y on to the delimiter t, or its end: sn_pat, X its length;
; Y after it. A \ before the delimiter: it is one of the characters
s_part: ldx #0
@o:     lda lbuf,y
        beq @r
        cmp t
        beq @d
.if VI_RX > 0
        cmp #'\'
        bne @s
        iny
        lda lbuf,y
        cmp t
        beq @s
        dey
        lda #'\'
        sta sn_pat,x
        inx
        iny
        lda lbuf,y
        beq @r
.endif
@s:     sta sn_pat,x
        inx
        iny
        bne @o
@d:     iny
@r:     rts

; ---- search -----------------------------------------------------------------

cmd_slash:
        ldx #0
        beq srch
cmd_quest:
        ldx #1
srch:   stx sdir
        jsr readline
        bcs @r
        ldx llen
        beq @go                 ; nothing typed: the last one again
        stx slen
:       dex
        bmi @go
        lda lbuf,x
        sta spat,x
        jmp :-
@go:    lda sdir
        sta sd_cur
        jsr do_search
@r:     lda #0
        sta chg
        rts

cmd_n:  lda sdir
        sta sd_cur
        jmp do_search
cmd_N:  lda sdir
        eor #1
        sta sd_cur
        ; (on)
; do_search: spat from the cursor on (sd_cur 0) or back, round the end
do_search:
        lda slen
        bne :+
        lda #<m_nopat
        ldy #>m_nopat
        jmp msg_set
:       jsr m_prep
        bcc :+
        rts
:       ld16 p, cp
        sub16 n, tend, c_tbeg
        lda sd_cur              ; on, from a line's last character: its end
        bne @l                  ;  (a $'s) is where the cursor is: past it
        tay
        lda (p),y
        cmp #CR
        beq @l
        iny
        lda (p),y
        cmp #CR
        bne @l
        inc16 p
@l:     lda sd_cur
        bne @bk
        inc16 p
        cmp16 p, tend
        bcc @tst
        ldi16 p, tbeg
        jsr @wr
        jmp @tst
@bk:    lda p
        cmp #<tbeg
        bne :+
        lda p+1
        cmp #>tbeg
        bne :+
        ld16 p, tend
        jsr @wr
:       dec16 p
@tst:   jsr m_at
        bcc @found
        dec16 n
        lda n
        ora n+1
        bne @l
        lda #<m_notfound
        ldy #>m_notfound
        jmp msg_set
@found: ldy #0                  ; at a line's end: its last character
        lda (p),y
        cmp #CR
        bne :+
        dec16 p
        lda (p),y
        cmp #CR
        bne :+
        inc16 p
:       ld16 cp, p
        jsr locate
        jsr getcol
        sta want
        rts
@wr:    lda #<m_wrap
        ldy #>m_wrap
        jmp msg_set

        .include "match.inc"

; ===========================================================================
; HELP (F7, F1, the key, :help): VI128.MD from VI128's drive, shown read-only;
; loaded after the text (the text, the yank and the undo untouched), each
; line made into rows: a kind byte (0 text, 1 heading, 2 a bullet's first
; row, 3 its next), the characters, a CR

help:   lda #0
        sta chg
        sub16 t, ulo, tend      ; 1 KB free at least
        lda t+1
        cmp #4
        bcs :+
        lda #<m_hroom
        ldy #>m_hroom
        jmp msg_set
:       ldx #H_NAMELEN-1
:       lda h_name,x
        sta nbuf,x
        dex
        bpl :-
        lda #H_NAMELEN
        sta nlen
        jsr f_open
        bcc @rd
        lda ecode
        cmp #62
        bne :+
        lda #<m_nohelp
        ldy #>m_nohelp
        jsr msg_set
:       rts
@rd:    ldx #2
        jsr CHKIN
        ld16 hfirst, tend
        ld16 q, tend
        sub16 s_lim, ulo, one
        lda #0
        sta hrows
        sta hrows+1
        sta heof
        sta s_done              ; (no room)
@ln:    ldx #0
@rc:    stx hi
        jsr CHRIN
        sta ch
        jsr READST
        sta heof
        ldx hi
        lda ch
        cmp #CR
        beq @le
        cpx #250
        bcs :+
        sta hline,x
        inx
:       lda heof
        beq @rc
@le:    stx hl
        jsr h_fmt
        lda heof
        beq @ln
        jsr CLRCHN
        lda #2
        jsr CLOSE
        jsr st_read
        lda #15
        jsr CLOSE
        lda s_done
        beq :+
        lda #<m_hroom
        ldy #>m_hroom
        jmp msg_set
:       jsr h_view
        jsr attr_fill
        ldx #10
        lda r10_on
        jsr vdc_set
        lda #1
        sta redraw
        rts

; h_put: A into the rows at q (no room: s_done set)
h_put:  pha
        cmp16 q, s_lim
        bcc :+
        pla
        lda #1
        sta s_done
        rts
:       pla
        ldy #0
        sta (q),y
        inc16 q
        rts

; h_fmt: hline (hl) as rows: # headings, - bullets, ` ($C0) and links' (X.MD)
; left out, wrapped at the words
h_fmt:  ldx #0
        stx hkind
        lda hl
        beq @clean
        lda hline
        cmp #'#'
        bne @bul
:       lda hline,x
        cmp #'#'
        bne :+
        inx
        cpx hl
        bcc :-
:       lda hline,x
        cmp #' '
        bne :+
        inx
:       lda #1
        sta hkind
        bne @clean
@bul:   cmp #'-'
        bne @clean
        lda hline+1
        cmp #' '
        bne @clean
        ldx #2
        stx hkind
@clean: ldy #0
@c:     cpx hl
        bcs @cd
        lda hline,x
        inx
        cmp #$C0                ; (` on the disk: asc2pet's code mark)
        beq @c
        cmp #'['
        bne @rb
        stx hcx                 ; [ of a link [TEXT](X): left out
:       lda hline,x
        inx
        cmp #']'
        beq :+
        cpx hl
        bcc :-
        bcs @lb
:       lda hline,x
        cmp #'('
        bne @lb
        ldx hcx
        jmp @c
@lb:    ldx hcx                 ; (not a link: kept)
        lda #'['
        bne @cs
@rb:    cmp #']'
        bne @cs
        lda hline,x             ; ](X.MD): left out
        cmp #'('
        beq :+
        lda #']'
        bne @cs
:       inx
        cpx hl
        bcs @cd
        lda hline,x
        cmp #')'
        bne :-
        inx
        jmp @c
@cs:    sta hcl,y
        iny
        jmp @c
@cd:    sty hcn
        lda #0
        sta hi
@row:   lda #80
        ldx hkind
        cpx #2
        bcc :+
        lda #78
:       sta hw
        lda hcn
        sec
        sbc hi
        cmp hw
        bcc @all
        beq @all
        lda hi                  ; the last space that fits
        clc
        adc hw
        tay
@sp:    lda hcl,y
        cmp #' '
        beq @br
        dey
        cpy hi
        bne @sp
        lda hi                  ; none: cut
        clc
        adc hw
        sta s_x
        jsr h_emit
        lda s_x
        sta hi
        jmp @next
@br:    sty s_x
        jsr h_emit
        ldy s_x
        iny
        sty hi
@next:  lda hkind
        cmp #2
        bne @row
        lda #3
        sta hkind
        bne @row
@all:   lda hcn
        sta s_x
        ; (on)
; h_emit: a row of hcl from hi to s_x
h_emit: lda hkind
        jsr h_put
        ldx hi
:       cpx s_x
        beq :+
        lda hcl,x
        stx hcx
        jsr h_put
        ldx hcx
        inx
        bne :-
:       lda #CR
        jsr h_put
        inc16 hrows
        rts

h_view: lda #0
        sta htop
        sta htop+1
        ldx #10                 ; no cursor
        lda #$20
        jsr vdc_set
@d:     jsr h_draw
@k:     jsr GETIN
        beq @k
        ldx #h_keys_n-1
:       cmp h_keys,x
        beq @f
        dex
        bpl :-
        bmi @k
@f:     lda h_act,x
        beq @r
        cmp #1
        bne :+
        lda #ROWS-2             ; a page on
        jsr h_on
        jmp @d
:       cmp #2
        bne :+
        lda #ROWS-2
        jsr h_back
        jmp @d
:       cmp #3
        bne :+
        lda #1
        jsr h_on
        jmp @d
:       cmp #4
        bne :+
        lda #1
        jsr h_back
        jmp @d
:       cmp #5
        bne :+
        lda #0
        sta htop
        sta htop+1
        jmp @d
:       ld16 htop, hrows        ; the end
        lda #0
        jsr h_on
        jmp @d
@r:     rts

; h_on, h_back: the top A rows on or back (kept on the help)
h_on:   clc
        adc htop
        sta htop
        bcc :+
        inc htop+1
:       sec                     ; at most hrows - 24
        lda hrows
        sbc #ROWS
        sta t
        lda hrows+1
        sbc #0
        sta t+1
        bcs :+
        lda #0
        sta t
        sta t+1
:       cmp16 t, htop
        bcs :+
        ld16 htop, t
:       rts
h_back: sta t
        lda #0
        sta t+1
        sub16 htop, htop, t
        bcs :+
        lda #0
        sta htop
        sta htop+1
:       rts

; h_draw: the rows from htop, their attributes too (headings reversed, a
; bullet from the upper case set)
h_draw: ld16 r, hfirst
        ld16 n, htop
@sk:    lda n
        ora n+1
        beq @go
        ldy #0
:       lda (r),y
        inc16 r
        cmp #CR
        bne :-
        dec16 n
        jmp @sk
@go:    lda #0
        sta r_row
        ld16 r_ln, htop
@row:   lda r_row
        cmp #ROWS
        bcc :+
        jmp @st
:       ldx #79
:       lda #' '
        sta sline,x
        lda attr
        sta hline,x
        dex
        bpl :-
        cmp16 r_ln, hrows
        bcs @out
        ldy #0
        lda (r),y
        sta hkind
        inc16 r
        ldx #0
        lda hkind
        cmp #2
        bne :+
        lda #$51                ; the ball
        sta sline
        lda attr
        and #$7F
        sta hline
        ldx #2
        bne @ch
:       cmp #3
        bne @ch
        ldx #2
@ch:    ldy #0
        lda (r),y
        inc16 r
        cmp #CR
        beq @out
        jsr pet2scr
        cpx #80
        bcs @ch
        sta sline,x
        lda hkind
        cmp #1
        bne :+
        lda attr
        ora #$40                ; reversed
        sta hline,x
:       inx
        jmp @ch
@out:   lda r_row
        jsr rowaddr
        jsr vdc_addr
        ldx #0
:       lda sline,x
        jsr vdc_put
        inx
        cpx #80
        bne :-
        ldx r_row
        clc
        lda mul80_lo,x
        adc atr
        pha
        lda mul80_hi,x
        adc atr+1
        tay
        pla
        jsr vdc_addr
        ldx #0
:       lda hline,x
        jsr vdc_put
        inx
        cpx #80
        bne :-
        inc r_row
        inc16 r_ln
        jmp @row
@st:    jsr sl_clear
        ldx #0
        ldi16 p, m_hstat
        jsr sl_asc
        ldx #66
        ld16 n, htop
        inc16 n
        jsr sl_num
        lda #'/'
        sta sline,x
        inx
        ld16 n, hrows
        jsr sl_num
        jmp sl_show

; ===========================================================================
; Files

; a2p, p2a: ASCII to PETSCII and back (cases swapped; LF for CR)
a2p:    cmp #$41
        bcc @r
        cmp #$5B
        bcs :+
        ora #$80
        rts
:       cmp #$61
        bcc @r
        cmp #$7B
        bcs @r
        and #$DF
@r:     rts
p2a:    cmp #CR
        bne :+
        lda #$0A
        rts
:       cmp #$41
        bcc @r
        cmp #$5B
        bcs :+
        ora #$20
        rts
:       cmp #$C1
        bcc @r
        cmp #$DB
        bcs @r
        and #$7F
@r:     rts

; mkname: nbuf = wname, ",S" (ftype) when it has no type, and ",A" (R W)
mkname: sta t
        ldx #0
        stx t+1
@c:     cpx wlen
        bcs @e
        lda wname,x
        sta nbuf,x
        cmp #','
        bne :+
        inc t+1
:       inx
        bne @c
@e:     lda t+1
        bne @m
        lda #','
        sta nbuf,x
        inx
        lda ftype
        sta nbuf,x
        inx
@m:     lda #','
        sta nbuf,x
        inx
        lda t
        sta nbuf,x
        inx
        stx nlen
        rts

; st_read: the command channel's answer into sbuf, its number in ecode;
; carry set: no drive
st_read:
        ldx #15
        jsr CHKIN
        bcs @no
        lda #0
        sta sx
        sta STATUS
@l:     jsr CHRIN
        cmp #CR
        beq @e
        ldx sx
        cpx #39
        bcs :+
        sta sbuf,x
        inc sx
:       jsr READST
        beq @l
@e:     ldx sx
        lda #0
        sta sbuf,x
        jsr CLRCHN
        lda sbuf
        and #$0F
        asl a
        sta ecode
        asl a
        asl a
        adc ecode
        sta ecode
        lda sbuf+1
        and #$0F
        adc ecode
        sta ecode
        clc
        rts
@no:    jsr CLRCHN
        lda #$FF
        sta ecode
        sec
        rts

; f_open: the command channel (15) and file 2 (nbuf) opened, the answer
; read; carry set when it failed (both closed, the answer the message)
f_open: lda #0
        jsr SETNAM
        lda #15
        ldx dev
        ldy #15
        jsr SETLFS
        jsr OPEN
        bcs @no
        lda nlen
        ldx #<nbuf
        ldy #>nbuf
        jsr SETNAM
        lda #2
        ldx dev
        ldy #2
        jsr SETLFS
        jsr OPEN
        bcs @no
        jsr st_read
        bcs @no
        lda ecode
        cmp #2
        bcc @r
        jsr f_close
        lda #<sbuf
        ldy #>sbuf
        jsr msg_set
        sec
@r:     rts
@no:    jsr f_close
        lda #$FF
        sta ecode
        lda #<m_nodev
        ldy #>m_nodev
        jsr msg_set
        sec
        rts

f_close:
        jsr CLRCHN
        lda #2
        jsr CLOSE
        lda #15
        jmp CLOSE

; dos_cmd: nbuf (nlen) to the command channel, the answer read
dos_cmd:
        lda nlen
        ldx #<nbuf
        ldy #>nbuf
        jsr SETNAM
        lda #15
        ldx dev
        ldy #15
        jsr SETLFS
        jsr OPEN
        bcs :+
        jsr st_read
:       lda #15
        jmp CLOSE

; file_load: the file fname into the text (SEQ, else USR); not there: a
; new file
file_load:
        jsr cur_name
        jsr mk_clear
        ldi16 tend, tbeg
        jsr undo_drop
        ldi16 p, tbeg
        jsr f_load
        bcc @got
        lda ecode
        cmp #62
        bne :+
        lda #<m_newfile
        ldy #>m_newfile
        jsr msg_set
:       jmp text_new
@got:   ld16 tend, p
        lda p                   ; empty: one line
        cmp #<tbeg
        bne :+
        lda p+1
        cmp #>tbeg
        bne :+
        lda #CR
        ldy #0
        sta (p),y
        inc16 tend
:       lda #0
        sta ncr
        sta ncr+1
        sta dirty
        ldi16 p, tbeg
        sub16 mlen, tend, c_tbeg
        jsr crcount
        ld16 nlines, ncr
        jmp gap_none

; f_load: the file wname (SEQ, else USR) read to p on (to ylo - 1 at most),
; p after it, a CR put at its end when it has none; carry set when it
; could not be opened (ecode; ftype S)
f_load: ld16 fl_at, p
        lda #'S'
        sta ftype
        lda #'R'
        jsr mkname
        jsr f_open
        bcc @rd
        lda ecode
        cmp #64                 ; FILE TYPE MISMATCH: a USR file?
        bne @nf
        lda #'U'
        sta ftype
        lda #'R'
        jsr mkname
        jsr f_open
        bcc @rd
@nf:    lda #'S'
        sta ftype
        sec
        rts
@rd:    ldx #2
        jsr CHKIN
        ld16 p, fl_at
        sub16 q, ylo, one
        lda #0
        sta lastcr
@l:     jsr CHRIN
        sta ch
        jsr READST
        sta st
        lda ascii
        beq @put
        lda ch
        cmp #$0A
        bne @a1
        ldx lastcr
        lda #0
        sta lastcr
        cpx #0
        bne @next               ; (CR LF: one line end)
        lda #CR
        sta ch
        bne @put
@a1:    ldx #0
        cmp #CR
        bne :+
        inx
:       stx lastcr
        jsr a2p
        sta ch
@put:   cmp16 p, q
        bcc :+
        lda #<m_toobig
        ldy #>m_toobig
        jsr msg_set
        jmp @close
:       lda ch
        ldy #0
        sta (p),y
        inc16 p
@next:  lda st
        beq @l
@close: jsr CLRCHN
        lda #2
        jsr CLOSE
        jsr st_read
        lda #15
        jsr CLOSE
        lda p                   ; no CR at its end: one put
        cmp fl_at
        bne :+
        lda p+1
        cmp fl_at+1
        beq @ok
:       ld16 q, p
        dec16 q
        ldy #0
        lda (q),y
        cmp #CR
        beq @ok
        lda #CR
        sta (p),y
        inc16 p
@ok:    clc
        rts

; file_save: the text into wname (A: scratched first); carry set when not
; written (the drive's answer said)
file_save:
        cmp #0
        beq @open
        lda #'S'                ; "S:NAME"
        sta nbuf
        lda #':'
        sta nbuf+1
        ldx #0
:       cpx wlen
        bcs :+
        lda wname,x
        cmp #','
        beq :+
        sta nbuf+2,x
        inx
        bne :-
:       inx
        inx
        stx nlen
        jsr dos_cmd
@open:  lda #'W'
        jsr mkname
        jsr f_open
        bcs @r
        ldx #2
        jsr CHKOUT
        bcs @err
        ld16 p, w_from
@l:     cmp16 p, w_to
        bcs @end
        ldy #0
        lda (p),y
        ldx ascii
        beq :+
        jsr p2a
:       jsr CHROUT
        inc16 p
        jmp @l
@end:   jsr CLRCHN
        lda #2
        jsr CLOSE
        jsr st_read
        lda #15
        jsr CLOSE
        lda ecode
        cmp #2
        bcs @dm
        lda #<m_written
        ldy #>m_written
        jsr msg_set
        clc
        rts
@dm:    lda #<sbuf
        ldy #>sbuf
        jsr msg_set
        sec
        rts
@err:   jsr f_close
        sec
@r:     rts

; ===========================================================================
        .segment "RODATA"

mul80_lo: .repeat 25, i
        .byte <(i*80)
        .endrepeat
mul80_hi: .repeat 25, i
        .byte >(i*80)
        .endrepeat
p10lo:  .byte <10000, <1000, <100, <10, <1
p10hi:  .byte >10000, >1000, >100, >10, >1
one:    .word 1
ft_kinds: .byte 1, 0, 1, 0          ; f F t T: the place too, or up to it
c_tbeg: .word tbeg
page:   .word ROWS-2
c_cr:   .byte CR
c_sp:   .byte ' '

; the commands
ctab:   .byte LC('i'), LC('a'), UC('I'), UC('A'), LC('o'), UC('O')
        .byte LC('x'), UC('X'), UC('D'), UC('C'), UC('S'), UC('Y')
        .byte LC('d'), LC('c'), LC('y'), LC('p'), UC('P'), LC('r')
        .byte UC('J'), LC('u'), '.', ':', '/', '?', LC('n'), UC('N')
        .byte K_CTRLF, K_CTRLB, UC('Z'), K_HELP, K_F1, K_F7, '@', LC('m')
        .byte '*', '#', UC('R'), K_CTRLD, K_CTRLU, '>', '<', K_TILDE, K_PI, K_PI2, 0
cjmp:   .word cmd_i-1, cmd_a-1, cmd_I-1, cmd_A-1, cmd_o-1, cmd_O-1
        .word cmd_x-1, cmd_X-1, cmd_D-1, cmd_C-1, cmd_S-1, cmd_Y-1
        .word op-1, op-1, op-1, cmd_p-1, cmd_P-1, cmd_r-1
        .word cmd_J-1, cmd_u-1, cmd_dot-1, cmd_colon-1, cmd_slash-1, cmd_quest-1, cmd_n-1, cmd_N-1
        .word cmd_ctrlf-1, cmd_ctrlb-1, cmd_Z-1, help-1, help-1, help-1, cmd_at-1, cmd_m-1
        .word cmd_star-1, cmd_hash-1, cmd_R-1, cmd_ctrld-1, cmd_ctrlu-1, op-1, op-1, cmd_tilde-1, cmd_tilde-1, cmd_tilde-1

; the motions: the key, the routine, the kind (0 up to the place, 1 the
; place too, 2 whole lines)
.define MOTIONS mv_left, mv_left, mv_left, mv_right, mv_right, mv_right, mv_down, mv_down, mv_up, mv_up, mv_bol, mv_fnb, mv_eol, mv_w, mv_b, mv_e, mv_goto, mv_g, mv_H, mv_M, mv_L, mv_nextl, mv_nextl, mv_prevl, mv_f, mv_Fb, mv_t, mv_Tb, mv_semi, mv_comma, mv_pct, mv_mk_l, mv_mk_c
mkeys:  .byte LC('h'), K_LEFT, K_DEL, LC('l'), K_RIGHT, ' ', LC('j'), K_DOWN
        .byte LC('k'), K_UP, '0', '^', '$', LC('w'), LC('b'), LC('e')
        .byte UC('G'), LC('g'), UC('H'), UC('M'), UC('L'), CR, '+', '-'
        .byte LC('f'), UC('F'), LC('t'), UC('T'), ';', ',', '%', $27, $C0, 0
mkind:  .byte 0, 0, 0, 0, 0, 0, 2, 2
        .byte 2, 2, 0, 0, 1, 0, 0, 1
        .byte 2, 2, 2, 2, 2, 2, 2, 2
        .byte 1, 0, 1, 0, 0, 0, 1, 2, 0
mjmp_lo: .lobytes MOTIONS
mjmp_hi: .hibytes MOTIONS

; the ex commands: their names' lengths (0 ends), where they are, the routines
ex_len: .byte 1, 1, 2, 1, 1, 3, 2, 1, 4, 1, 1, 1, 0
ex_at:  .byte 0, 1, 2, 4, 5, 6, 6, 9, 10, 10, 14, 15
ex_names: .byte "WQWQXESETSHELPDR"
ex_jmp: .word ex_w-1, ex_q-1, ex_wq-1, ex_x-1, ex_e-1, ex_set-1, ex_set-1, ex_s-1, help-1, help-1, ex_d-1, ex_r-1

m_title:  .byte "VI128 ", VI128_VERSION, 0
m_insert: .byte "-- INSERT --", 0
m_replace: .byte "-- REPLACE --", 0
m_wpart:  .byte "Use :n,mw NAME", 0
br_ch:  .byte "(", ")", "[", "]", $7B, $7D
br_mt:  .byte ")", "(", "]", "[", $7D, $7B
c_half: .word HALF
m_noname: .byte "[No Name]", 0
m_plus:   .byte " [+]", 0
m_lines:  .byte " lines", 0
m_ascii:  .byte "  ascii", 0
m_full:   .byte "Memory full", 0
m_noundo: .byte "No undo", 0
m_ybig:   .byte "Too big to yank", 0
m_dirty:  .byte "No write since last change (add ! to override)", 0
m_nofile: .byte "No file name", 0
m_notfound: .byte "Pattern not found", 0
m_nopat:  .byte "No previous pattern", 0
m_wrap:   .byte "Search wrapped", 0
m_written: .byte "Written", 0
m_newfile: .byte "New file", 0
m_toobig: .byte "File too big: cut short", 0
m_badcmd: .byte "Not an editor command", 0
m_badset: .byte "Unknown option (nu, ic, ascii, sw=n)", 0
m_nodev:  .byte "Device not present", 0
m_subst:  .byte " substitutions", 0
.if VI_RX = 2
m_badpat: .byte "Bad pattern", 0
.endif
m_badsub: .byte "Use :s/old/new/", 0
hist_lo:
        .repeat HIST_N, i
        .byte <(hist+i*(LINE_MAX+1))
        .endrepeat
hist_hi:
        .repeat HIST_N, i
        .byte >(hist+i*(LINE_MAX+1))
        .endrepeat
h_keys: .byte K_ESC, K_STOP, K_LARR, K_HELP, K_F1, K_F7, LC('q'), ' ', K_CTRLF, K_CTRLB, LC('b')
        .byte LC('j'), K_DOWN, CR, LC('k'), K_UP, LC('g'), K_HOME, UC('G')
h_keys_n = * - h_keys
h_act:  .byte 0, 0, 0, 0, 0, 0, 0, 1, 1, 2, 2
        .byte 3, 3, 3, 4, 4, 5, 5, 6
m_hroom:  .byte "No room for help", 0
m_nohelp: .byte "No help: VI128.MD", 0
m_hstat:  .byte "VI128.MD   SPACE B j k: pages, rows   ESC q F7: back", 0
h_name:   .byte "VI128.MD,S,R"
H_NAMELEN = * - h_name
txt_40:   .byte CR, "VI128 IS ON THE 80-COLUMN SCREEN", CR, 0

; ===========================================================================
        .segment "BSS"

tilde_b: .res TILDE_MAX         ; (~: the letters turned)
vars:                           ; (cleared at the start)
cp:     .res 2                  ; the cursor, its line's start and number,
ls:     .res 2                  ;  the column wanted (j k; $FF: the end):
cl:     .res 2                  ;  in this order (save_cur)
want:   .res 1
cp0:    .res 2                  ; (an operator's start)
ls0:    .res 2
cl0:    .res 2
want0:  .res 1
cl1:    .res 2
top:    .res 2                  ; the screen's first line, its number
topln:  .res 2
leftcol: .res 1                 ; the first column shown
width:  .res 1                  ; the columns for text (80, 74 with nu)
tend:   .res 2                  ; the text's end
ylo:    .res 2                  ; the yank's start (to TOP)
ulo:    .res 2                  ; the undo's text (to ylo)
gap_lo: .res 2                  ; the gap (insert mode)
gap_hi: .res 2
nlines: .res 2
dirty:  .res 1
ylen:   .res 2
ylw:    .res 1                  ; the yank is lines
ycr:    .res 2
u_ok:   .res 1                  ; the undo: valid, where, the new text's
u_pos:  .res 2                  ;  length, the old's (at ulo)
u_ilen: .res 2
u_dlen: .res 2
un_at:  .res 2
chg_p:  .res 2                  ; change's arguments
chg_d:  .res 2
chg_src: .res 2
chg_rlen: .res 2
chg_rn: .res 2
chg_i:  .res 2
chg:    .res 1                  ; this command changed the text
yk_p:   .res 2
yk_len: .res 2
yk_lw:  .res 1
yk_lo:  .res 2
yk_u:   .res 2
yk_nu:  .res 2
mlen:   .res 2
ncr:    .res 2
n:      .res 2
redraw: .res 1                  ; all rows to be drawn again
redraw1: .res 1                 ; the cursor's row
r_row:  .res 1
r_one:  .res 1
r_eot:  .res 1
r_left: .res 1
r_x:    .res 1
r_ln:   .res 2
fv_c:   .res 1
sl_x:   .res 1
msgp:   .res 2
insmode: .res 1
ins_cont: .res 1
ins_extra: .res 1
ins_start: .res 2
count:  .res 2
hascount: .res 1
key:    .res 1
opk:    .res 1
op_kind: .res 1
op_a:   .res 2
op_b:   .res 2
op_len: .res 2
op_lw:  .res 1
op_cl:  .res 2
wc:     .res 1
rch:    .res 1
pbefore: .res 1
pkey:   .res 1
pn:     .res 1
replay: .res 1
rpi:    .res 1
rec_on: .res 1
rec_len: .res 1
rec_bad: .res 1
dot_len: .res 1
mvec:   .res 2
nu:     .res 1
ascii:  .res 1
ic:     .res 1                  ; :set ic: $80
s_pe:   .res 2                  ; :s: the last match's end
lprompt: .res 1
llen:   .res 1
hpos:   .res 1                  ; readline: the ex line recalled (0 none)
hhead:  .res 1                  ; hist's next slot
hcount: .res 1                  ; the lines in hist
exwl:   .res 1
bang:   .res 1
exarg:  .res 1
sv_cur: .res 1
sv_on:  .res 1
sdir:   .res 1
sd_cur: .res 1
slen:   .res 1
lastcr: .res 1
ch:     .res 1
st:     .res 1
sx:     .res 1
ecode:  .res 1
ftype:  .res 1
nlen:   .res 1
wlen:   .res 1
flen:   .res 1
swapped: .res 1
mk_over: .res 1                 ; a motion's kind, when it decides (; ,)
fch:    .res 1                  ; the last f F t T: the character, which
ftyp:   .res 1                  ;  (0 f, 1 F, 2 t, 3 T; $FF none)
fcur:   .res 1
hasr:   .res 1                  ; an ex range: given, its lines
ra:     .res 2
rb:     .res 2
sn_len: .res 1                  ; :s: the new text's length, every one on
                                ;  the line (g), how many
s_g:    .res 1
s_n:    .res 2
s_done: .res 1
s_last: .res 2
s_from: .res 2
s_end:  .res 2
s_new:  .res 2
s_len:  .res 2
s_lim:  .res 2
s_ln:   .res 2
s_x:    .res 1
hfirst: .res 2                  ; the help: its rows, how many, the top
hrows:  .res 2
htop:   .res 2
hl:     .res 1
hcn:    .res 1
hkind:  .res 1
hw:     .res 1
hi:     .res 1
hcx:    .res 1
heof:   .res 1
vars_end:
        .assert vars_end - vars < 256, error, "vars: too many"

sp_save: .res 1
dev:    .res 1
mmu_save: .res 1
locks_save: .res 1
rpt_save: .res 1
clk_save: .res 1
r10_save: .res 1
r10_on: .res 1                  ; the cursor's mode while editing
attr:   .res 1                  ; the text's attribute
hline:  .res 256                ; (the help: a line read, cleaned)
hcl:    .res 256
scr:    .res 2                  ; the VDC's screen and attributes
atr:    .res 2
zp_save: .res QZP_N
fname:  .res NAME_MAX
wname:  .res NAME_MAX
nbuf:   .res NAME_MAX+8
sbuf:   .res 40
lbuf:   .res LINE_MAX+1
icount: .res 1                  ; an insert's count (3ix)
ic_n:   .res 1
ic_len: .res 2
ic_p:   .res 2
ic_k:   .res 2
rmode:  .res 1                  ; R: replacing
rsp:    .res 1                  ; R: rstk's length
rk:     .res 1
sw:     .res 1                  ; > <: the spaces
mk_at:  .res 2                  ; mk_fix: a change at, its old and new length
mk_old: .res 2
mk_new: .res 2
pc_c:   .res 1                  ; %: the bracket, its match, the depth
pc_m:   .res 1
pc_d:   .res 1
w_from: .res 2                  ; file_save: the text written
w_to:   .res 2
fl_at:  .res 2                  ; f_load: where it reads to
marks:  .res 2*26               ; m a-z: the places (0: none)
rstk:   .res 256                ; R: the letters typed over (CR: none)
hist:   .res HIST_N*(LINE_MAX+1) ; the last ex lines: a length, the letters
spat:   .res LINE_MAX
sn_pat: .res LINE_MAX
sline:  .res 80
dbuf:   .res 5
dot:    .res DOT_MAX
rec:    .res DOT_MAX
exw:    .res 8
mbuf:   .res 24
m_len:  .res 1                  ; match.inc's: the match's length
m_c:    .res 1
.if VI_RX > 0
m_q:    .res 1
.endif
.if VI_RX = 1
m_d:    .res 1                  ; the *s at work, ways tried
m_try:  .res 2
m_y:    .res 1
m_nx:   .res 1                  ; the item: its end, kind, class
m_k:    .res 1
m_neg:  .res 1
m_cs:   .res 1
m_ch:   .res 1
m_lo:   .res M_DEPTH            ; each *: from, now to, the pattern after it
m_hi:   .res M_DEPTH
m_go:   .res M_DEPTH
.elseif VI_RX = 2
m_ls:   .res 2                  ; m_buf's line: its start, end, length
m_le:   .res 2
m_n:    .res 1
m_buf:  .res 254
.endif
        .res 1                  ; (m_prep: a CR, the line before the first)
tbeg:                           ; the text, from here to TOP
