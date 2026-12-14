; ===========================================================================
; regex - REGEX, a regular expression tester (docs/REGEX.md): a pattern
; at the top, eight lines of text below, each line's match shown as it is
; typed (the match one paper colour, groups 1-3 three others), its span
; and its groups' under it; an error in the pattern shown where it is; the
; steps the matcher took on the status line. For working on the engine,
; common/regex.inc, which VI128, txed64 and the shells may use later.
;
;   REGEX [NAME.RX] [/Dn]   from a shell or BASIC; a test set named: loaded
;
; A test set (NAME.RX, SEQ): the pattern, then the lines, each ending in
; a CR, PETSCII as typed (| { } as $7C $7B $7D).
; ===========================================================================

        .include "sys.inc"
        .import __BSS_RUN__, __BSS_SIZE__
        .include "proginfo.inc"
THEME_MODES = 3                 ; light and dark (theme.inc)
        .include "theme.inc"
GLYPHS_FONT = 0                 ; chars14_mac (docs/FONT.md)
        .include "font.inc"

.define REGEX_VERSION "0.01"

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
KEY_CLR   = $93
KEY_F1    = $85
KEY_F3    = $86
KEY_F5    = $87
KEY_BACK  = $5F                 ; the back arrow
KEY_CBM_Q = $AB                 ; C= + Q
KEY_CBM_S = $AE                 ; C= + S
KEY_CBM_O = $B9                 ; C= + O
KEY_CBM_D = $AC                 ; C= + D
KEY_CLOSE = $FF                 ; (the close box clicked)
KEY_BAR   = $DD                 ; SHIFT + -: |
KEY_LBR   = $BA                 ; SHIFT + @: {
KEY_RBR   = $C0                 ; SHIFT + *: }

; the screen
ROW_PAT  = 2                    ; the pattern
ROW_ERR  = 3                    ; its error, or what it compiled to
ROW_LINE = 5                    ; the lines: a row of text, a row of results
ROW_HELP = 22                   ; the keys (22, 23)
STA_ROW  = 24                   ; the status line

NLINES   = 8
NFIELDS  = NLINES + 1           ; the pattern, the lines
FLEN     = 38                   ; a field's most characters
FSIZE    = 40
LIMIT    = 5000                 ; the steps a line may take
LF_CMD   = 15
LF_FILE  = 2
NAME_MAX = 16

G_LBR    = $E0                  ; REGEX's glyphs in the font's spare codes
G_BAR    = $E1
G_RBR    = $E2

; pet "TEXT": ASCII in the source as PETSCII (a-z $41-$5A, A-Z $C1-$DA)
.macro pet str
        .repeat .strlen(str), i
          .if .strat(str, i) >= $61 && .strat(str, i) <= $7A
            .byte .strat(str, i) - $20
          .elseif .strat(str, i) >= $41 && .strat(str, i) <= $5A
            .byte .strat(str, i) + $80
          .else
            .byte .strat(str, i)
          .endif
        .endrep
.endmacro

        .segment "ZEROPAGE"     ; $FB-$FE
zp:     .res 2                  ; pointers
zq:     .res 2
        .segment "ZPX": zeropage ; $F7-$FA
dp:     .res 2                  ; the screen
ep:     .res 2                  ;  and its colour RAM
        .segment "ZPRX": zeropage ; $22-$23
rx_p:   .res 2                  ; the engine's (regex.inc)
RX_ZP = rx_p

        .segment "LOADADDR"
        .word $0801

        .include "regex.r64.inc"        ; (its resource lines: REGEX.R64)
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
        jsr irq_on
        lda frame
:       cmp frame
        beq :-
        jsr mouse_init
        jsr set_examples
        lda #0
        jsr example
        jsr focus_set
        jsr draw_screen
        lda nlen                ; a test set named: loaded
        beq :+
        jsr do_load
:

; the main loop: once a frame the mouse and the keys; when there is
; nothing to do, the pattern compiled or a line matched (one a frame, so
; a key is never kept waiting long)
main:   jsr tick
        bcc :+
        jsr click
        jmp main
:       jsr GETIN
        beq @work
        jsr key
        jmp main
@work:  lda pdirty
        beq :+
        jsr compile
        jmp main
:       ldx #0
:       lda ldirty,x
        bne :+
        inx
        cpx #NLINES
        bne :-
        jmp main
:       txa
        jsr match_line
        jmp main

; ---------------------------------------------------------------------------
; The keys

; key: the key A (PETSCII, as GETIN gives it, or a key clicked)
key:    sta kc
        lda msg_on              ; a message goes with the next key
        beq :+
        lda #0
        sta msg_on
        jsr draw_status
:       lda overlay             ; the help or the program shown: back
        beq :+
        lda #0
        sta overlay
        jmp draw_screen
:       lda nmode               ; a file's name being typed
        beq :+
        jmp name_key
:       lda kc
        cmp #KEY_CBM_Q
        beq @quit
        cmp #KEY_CLOSE
        beq @quit
        cmp #KEY_STOP
        bne :+
@quit:  jmp quit
:       cmp #KEY_UP
        bne @nup
        ldx focus
        bne :+
        rts
:       dex
        jmp go_focus
@nup:   cmp #KEY_DOWN
        beq @next
        cmp #KEY_RETURN
        bne :+
@next:  ldx focus
        cpx #NFIELDS-1
        bcs @r
        inx
        jmp go_focus
:       cmp #KEY_F1
        bne :+
        jmp show_help
:       cmp #KEY_F5
        bne :+
        jmp show_prog
:       cmp #KEY_F3
        bne :+
        ldx exn                 ; the next example pattern
        inx
        cpx #NEX
        bcc @ex
        ldx #0
@ex:    txa
        jsr example
        jsr focus_set
        lda #0
        jsr draw_field
        jmp draw_field0
:       cmp #KEY_CBM_D          ; C= D: light, dark (for the session)
        bne :+
        lda dark
        eor #1
        sta dark
        jsr thm_set
        jmp draw_screen
:       cmp #KEY_CBM_S
        bne :+
        lda #1
        bne @name
:       cmp #KEY_CBM_O
        bne :+
        lda #2
@name:  sta nmode
        sta nfresh
        jmp draw_status
:       cmp #KEY_CLR            ; CLR: the field emptied
        bne :+
        lda #0
        sta le_len
        sta le_pos
        jmp edited
:       jsr le_key              ; CRSR, HOME, DEL
        bcs :+
        jmp edited
:       jsr typed               ; a character to type
        bcs @r
        jsr le_type
        jmp edited
@r:     rts

; typed: kc as the byte typed (carry clear), or carry set: not one
typed:  lda kc
        ldx #2
:       cmp key_meta,x          ; | { }: their ASCII codes
        beq @meta
        dex
        bpl :-
        cmp #$A0                ; SHIFT + SPACE: a space
        bne :+
        lda #' '
:       cmp #$20
        bcc @no
        cmp #$60
        bcc @ok
        cmp #$C1
        bcc @no
        cmp #$DB
        bcs @no
@ok:    clc
        rts
@meta:  lda meta_code,x
        clc
        rts
@no:    sec
        rts
key_meta:  .byte KEY_BAR, KEY_LBR, KEY_RBR
meta_code: .byte $7C, $7B, $7D

; edited: the field changed: its length kept, drawn, matched again
edited: ldx focus
        lda le_len
        sta flen,x
        txa
        bne :+
        inc pdirty              ; the pattern: all of it again
        jmp draw_field0
:       dex
        lda #1
        sta ldirty,x
        jsr draw_field0
        jmp draw_status

; go_focus: the field X chosen (the cursor at its end)
go_focus:
        lda focus
        pha
        stx focus
        jsr focus_set
        pla
        jsr draw_field          ; the one left
        jsr draw_field0
        jmp draw_status

; focus_set: the line editor on the field chosen, the cursor at its end
focus_set:
        ldx focus
        lda flen,x
        sta le_len
        lda #FLEN
        sta le_max
        lda fb_lo,x
        ldy fb_hi,x
        jmp le_init

; example: the example pattern A into the pattern field
example:
        sta exn
        tax
        lda ex_at,x
        tay
        ldx #0
:       lda ex_pat,y
        beq :+
        sta fbuf,x
        iny
        inx
        bne :-
:       stx flen
        inc pdirty
        rts

; set_examples: the lines as shipped
set_examples:
        ldy #0
        ldx #1                  ; the field
@f:     lda fb_lo,x
        sta zp
        lda fb_hi,x
        sta zp+1
        sty tt
        lda #0
        sta tt+1
@c:     ldy tt
        lda ex_lines,y
        inc tt
        cmp #0
        beq @e
        ldy tt+1
        sta (zp),y
        inc tt+1
        bne @c
@e:     lda tt+1
        sta flen,x
        ldy tt
        inx
        cpx #NFIELDS
        bne @f
        lda #1
        ldx #NLINES-1
:       sta ldirty,x
        dex
        bpl :-
        rts

; ---------------------------------------------------------------------------
; The engine: the pattern compiled, a line matched

compile:
        lda #0
        sta pdirty
        lda #<fbuf
        sta rx_p
        lda #>fbuf
        sta rx_p+1
        lda flen
        jsr rx_compile
        bcc :+
        sta perr                ; an error: where
        lda rx_epos
        sta pepos
        lda #0
        beq :++
:       lda rx_n
        sta pbytes
        lda #1
:       sta pat_ok
        ldx #NLINES-1           ; every line matched again
        lda #1
:       sta ldirty,x
        dex
        bpl :-
        jsr draw_err
        ldx #NLINES-1           ; the lines' results cleared
:       lda #$FE
        sta res_st,x
        dex
        bpl :-
        jsr draw_lines
        jmp draw_status

; match_line: line A matched (when the pattern is good), drawn
match_line:
        sta li
        tax
        lda #0
        sta ldirty,x
        lda pat_ok
        beq @draw
        inx
        lda fb_lo,x
        sta rx_p
        lda fb_hi,x
        sta rx_p+1
        lda #<LIMIT
        sta rx_limit
        lda #>LIMIT
        sta rx_limit+1
        lda #0
        sta rx_start
        lda flen,x
        jsr rx_exec
        bcc @st
        ldx #2                  ; 2 too many steps, 3 too deep
        cmp #RXE_STEPS
        beq :+
        inx
:       txa
@st:    ldx li
        sta res_st,x
        lda rx_steps
        sta res_slo,x
        lda rx_steps+1
        sta res_shi,x
        ldy rs_off,x
        ldx #0
:       lda rx_slot,x
        sta res_slot,y
        iny
        inx
        cpx #RX_NCAP
        bne :-
@draw:  lda li
        clc
        adc #1
        jsr draw_field
        lda li
        jsr draw_res
        jmp draw_status

; ---------------------------------------------------------------------------
; The mouse: once a frame, the pointer moved; carry set when the left
; button was pressed: mc_row, mc_col (as CALC)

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
@still: lda in_p1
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

; click: the close box, a field (the cursor where clicked), a key named on
; the keys' rows
click:  lda overlay
        ora nmode
        beq :+
        lda #KEY_STOP           ; the help, a name typed: as STOP
        jmp key
:       lda mc_row
        bne :+
        lda mc_col
        bne @r
        jmp quit
:       cmp #ROW_PAT
        bne :+
        ldx #0
        beq @field
:       cmp #ROW_HELP
        bcs @keys
        sec
        sbc #ROW_LINE
        bcc @r
        lsr a
        cmp #NLINES
        bcs @r
        tax
        inx
@field: cpx focus
        beq :+
        jsr go_focus
:       lda mc_col              ; the cursor at the column (at most the end)
        beq @end
        sec
        sbc #1
        cmp le_len
        bcc :+
@end:   lda le_len
:       sta le_pos
        jmp draw_field0
@keys:  ldx #NBTN-1
:       lda mc_row
        cmp btn_row,x
        bne @nx
        lda mc_col
        cmp btn_c0,x
        bcc @nx
        cmp btn_c1,x
        bcs @nx
        lda btn_key,x
        jmp key
@nx:    dex
        bpl :-
@r:     rts

; the keys on rows 22 and 23: the row, the first column, the one after
btn_row: .byte ROW_HELP, ROW_HELP, ROW_HELP, ROW_HELP, ROW_HELP, ROW_HELP+1, ROW_HELP+1
btn_c0:  .byte 0, 8, 19, 27, 36, 0, 9
btn_c1:  .byte 7, 18, 26, 35, 40, 8, 17
btn_key: .byte KEY_F1, KEY_F3, KEY_F5, KEY_CBM_D, KEY_STOP, KEY_CBM_O, KEY_CBM_S
NBTN = * - btn_key

; ---------------------------------------------------------------------------
; The IRQ: once a frame (as CALC's)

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

; thm_set: the colours of the theme (dark 0 light, 1 dark) into c_ink ..;
; the border and the ink. theme.inc's two sets (docs/GUI.md), picked as
; REGEX runs: the system's (KEEP_PREFS's KP_DARK), C= D swaps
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
; COL_INK COL_FRAME COL_PAPER COL_BTN COL_KEY COL_EDIT, then the match
; (COL_SEL), groups 1-3 (COL_ON, COL_KEY, COL_VOICE3 / dark COL_TRACE),
; the cursor (COL_FRAME)
thm_tab:   .byte 0, 12, 1, 15, 7, 7, 3, 13, 7, 14, 12   ; light (theme.inc)
           .byte 1, 11, 0, 12, 4, 9, 6, 8, 4, 14, 11    ; dark (theme.inc)
THM_N = 11

quit:   jmp sys_quit
        .include "app.inc"

; make_glyphs: { | } into the font's spare codes (a set bit is paper)
make_glyphs:
        ldx #3*8-1
:       lda glyph_bits,x
        eor #$FF
        sta font + G_LBR*8,x
        dex
        bpl :-
        rts

; ---------------------------------------------------------------------------
; The screen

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
        lda #<txt_title
        ldy #>txt_title
        jsr prp
        lda #CH_BLOCK
        jsr putc
        ldx #ROW_PAT-1          ; the labels
        ldy #1
        jsr at
        lda #<txt_plab
        ldy #>txt_plab
        jsr prp
        ldx #ROW_LINE-1
        ldy #1
        jsr at
        lda #<txt_llab
        ldy #>txt_llab
        jsr prp
        ldx #ROW_HELP
        ldy #0
        jsr at
        lda #<txt_help1
        ldy #>txt_help1
        jsr prp
        ldx #ROW_HELP+1
        ldy #0
        jsr at
        lda #<txt_help2
        ldy #>txt_help2
        jsr prp
        lda #0
        jsr draw_field
        jsr draw_err
        jsr draw_lines
        jmp draw_status

; draw_lines: every line and its results
draw_lines:
        lda #0
        sta dl
:       lda dl
        clc
        adc #1
        jsr draw_field
        lda dl
        jsr draw_res
        inc dl
        lda dl
        cmp #NLINES
        bne :-
        rts

; draw_field: field A (0 the pattern, 1-8 the lines): the mark of the one
; chosen, its text (a line's matches in their colours), the cursor
draw_field0:
        lda focus
draw_field:
        sta df
        tax
        lda frow,x
        tax
        ldy #0
        jsr at
        lda c_paper
        sta pcol
        lda #CH_BLOCK           ; the mark
        ldx df
        cpx focus
        bne :+
        lda #CH_RIGHT
:       jsr putc
        ldx df
        lda fb_lo,x
        sta zq
        lda fb_hi,x
        sta zq+1
        lda flen,x
        sta dlen
        lda #0
        sta dp_i
@c:     lda dp_i
        jsr cell_col
        ldy dp_i
        cpy #FLEN+1
        bcs @r
        lda #CH_BLOCK
        cpy dlen
        bcs :+
        lda (zq),y
        jsr pet2f
:       jsr putc
        inc dp_i
        bne @c
@r:     rts

; cell_col: pcol for the cell at A of the field df: the cursor, a line's
; match and its groups 1-3 (the higher on top), else the paper
cell_col:
        sta tc
        ldx df
        cpx focus
        bne :+
        cmp le_pos
        bne :+
        lda c_cur
        sta pcol
        rts
:       lda c_paper
        sta pcol
        txa
        beq @r                  ; the pattern
        dex
        lda res_st,x
        cmp #1
        bne @r
        lda pat_ok
        beq @r
        ldy rs_off,x
        ldx #0                  ; the match, groups 1-3
@g:     lda res_slot,y
        cmp #$FF
        beq @n
        lda tc
        cmp res_slot,y
        bcc @n
        cmp res_slot+1,y
        bcs @n
        lda c_sel,x
        sta pcol
@n:     iny
        iny
        inx
        cpx #4
        bne @g
@r:     rts

; draw_err: under the pattern: its error and where (^), or what it
; compiled to
draw_err:
        ldx #ROW_ERR
        ldy #0
        jsr at
        lda c_paper
        sta pcol
        jsr clr_row
        lda pat_ok
        beq :+
        ldx #ROW_ERR
        ldy #1
        jsr at
        lda c_btn
        sta pcol
        lda #<txt_gr
        ldy #>txt_gr
        jsr pr
        lda rx_ngrp
        jsr pdec8
        lda #<txt_groups
        ldy #>txt_groups
        jsr pr
        lda pbytes
        jsr pdec8
        lda #<txt_bytes
        ldy #>txt_bytes
        jmp pr
:       ldx #ROW_ERR
        ldy pepos
        iny
        cpy #26
        bcc :+
        ldy #26
:       jsr at
        lda c_edit
        sta pcol
        lda #$9E                ; the up arrow, under the place
        jsr putc
        lda #' '
        jsr putch
        ldx perr
        lda err_lo-1,x
        ldy err_hi-1,x
        jmp pr

; draw_res: the results of line A: its match and groups, or none
draw_res:
        sta dr
        asl a
        adc #ROW_LINE+1
        tax
        ldy #0
        jsr at
        lda c_paper
        sta pcol
        jsr clr_row
        lda pat_ok
        bne :+
        rts
:
        ldx dr
        ldy #2
        lda res_st,x
        cmp #$FE
        bne :+
        rts
:
        pha
        lda dr
        asl a
        adc #ROW_LINE+1
        tax
        jsr at
        pla
        beq @none
        cmp #1
        beq @match
        tax
        lda c_edit
        sta pcol
        lda txt_lo-2,x          ; too many steps, too deep
        ldy txt_hi-2,x
        jmp pr
@none:  lda c_btn
        sta pcol
        lda #<txt_none
        ldy #>txt_none
        jmp pr
@match: ldx dr
        lda rs_off,x
        sta dsi
        lda #0
        sta dg
@g:     lda dg
        beq :+
        cmp rx_ngrp
        beq :+
        bcs @r
:       ldx dg                  ; this group's colour
        lda c_paper
        cpx #4
        bcs :+
        lda c_sel,x
:       sta pcol
        lda cx                  ; room left?
        cmp #FLEN-6
        bcs @r
        lda dg
        beq :+
        ora #'0'
        jsr putch
        lda #':'
        jsr putch
:
        ldy dsi
        lda res_slot,y
        cmp #$FF
        beq @un
        jsr pdec8
        lda #'-'
        jsr putch
        ldy dsi
        lda res_slot+1,y
        jsr pdec8
        jmp @sp
@un:    lda #'-'
        jsr putch
@sp:    lda c_paper
        sta pcol
        lda #' '
        jsr putch
        inc dsi
        inc dsi
        inc dg
        lda dg
        cmp #10
        bcc @g
@r:     rts

; draw_status: a message, the name being typed, or the steps
draw_status:
        ldx #STA_ROW
        ldy #0
        jsr at
        lda c_edit
        sta pcol
        jsr clr_row
        ldx #STA_ROW
        ldy #1
        jsr at
        lda msg_on
        beq :+
        lda #<stbuf
        ldy #>stbuf
        jmp pr
:       lda nmode
        beq :+
        jmp name_status
:       lda c_paper
        sta pcol
        ldx focus
        bne @line
        lda #<txt_spat          ; the pattern: every line's steps
        ldy #>txt_spat
        jsr pr
        lda #0
        sta tt
        sta tt+1
        ldx #NLINES-1
:       lda res_st,x
        cmp #$FE
        beq @n
        lda tt
        clc
        adc res_slo,x
        sta tt
        lda tt+1
        adc res_shi,x
        sta tt+1
@n:     dex
        bpl :-
        jmp pdec16
@line:  lda #<txt_sline
        ldy #>txt_sline
        jsr pr
        lda focus
        jsr pdec8
        lda #<txt_steps
        ldy #>txt_steps
        jsr pr
        ldx focus
        dex
        lda res_st,x
        cmp #$FE
        beq @r
        lda res_slo,x
        sta tt
        lda res_shi,x
        sta tt+1
        jsr pdec16
        lda #<txt_limit
        ldy #>txt_limit
        jmp pr
@r:     rts

; show_help: F1, the syntax and the keys over the screen (a key back)
show_help:
        lda #1
        sta overlay
        jsr clr_body
        ldx #1
        lda #<txt_syntax
        sta zp
        lda #>txt_syntax
        sta zp+1
@l:     stx dl
        ldy #0
        jsr at
        lda c_paper
        sta pcol
        lda zp
        ldy zp+1
        jsr prp
        sec                     ; past its 0
        tya
        adc zp
        sta zp
        bcc :+
        inc zp+1
:       ldy #0
        lda (zp),y
        beq :+                  ; (two 0s: the end)
        ldx dl
        inx
        cpx #STA_ROW
        bne @l
:       rts

; show_prog: F5, the program the pattern compiled to, in hex
show_prog:
        lda #1
        sta overlay
        jsr clr_body
        ldx #1
        ldy #1
        jsr at
        lda c_btn
        sta pcol
        lda #<txt_prog
        ldy #>txt_prog
        jsr pr
        lda pat_ok
        beq @r
        lda #0
        sta dl
@b:     lda dl
        cmp pbytes
        bcs @r
        and #$0F                ; 16 a row
        bne :+
        lda dl
        lsr a
        lsr a
        lsr a
        lsr a
        clc
        adc #3
        tax
        ldy #2
        jsr at
:       ldx dl
        lda rx_prog,x
        jsr phex
        lda dl
        and #3
        cmp #3
        bne :+
        lda #' '
        jsr putch
:       inc dl
        bne @b
@r:     rts

; clr_body: rows 1-24 paper
clr_body:
        ldx #1
:       stx dl
        ldy #0
        jsr at
        lda c_paper
        sta pcol
        jsr clr_row
        ldx dl
        inx
        cpx #25
        bne :-
        rts

; clr_row: the row of dp in pcol
clr_row:
        ldy #39
:       lda #CH_BLOCK
        sta (dp),y
        lda pcol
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

; pr: the text at A/Y (ASCII, 0 at its end), in pcol
pr:     sta zq
        sty zq+1
        ldy #0
:       lda (zq),y
        beq :+
        jsr putch
        iny
        bne :-
:       rts

; prp: the same with the marks: ~ the next character a key (c_key), 1-5
; the paper from then on (c_paper, c_sel, groups 1-3); Y its 0 at the end
prp:    sta zq
        sty zq+1
        lda c_paper
        sta pp_col
        ldy #0
@c:     lda pp_col
        sta pcol
        sty pp_y
        lda (zq),y
        beq @r
        cmp #'~'
        bne :+
        iny
        lda c_key
        sta pcol
        lda (zq),y
        bne @p
:       cmp #7
        bcs @p
        tax
        ldy mark_c-1,x
        lda c_ink,y
        sta pp_col
        ldy pp_y
        iny
        bne @c
@p:     jsr putch
        iny
        bne @c
@r:     rts
mark_c: .byte c_paper-c_ink, c_sel-c_ink, c_g1-c_ink, c_g2-c_ink, c_g3-c_ink, c_btn-c_ink

; putch: the ASCII character A (| { } REGEX's own glyphs)
putch:  cmp #$7B
        bcc :+
        cmp #$7E
        bcs :+
        adc #G_LBR-$7B          ; (carry clear)
        bne putc
:       jsr scr_asc
; putc: the font code A at dp + cx, in pcol (A X Y kept)
putc:   sty pc_y
        pha
        lda cx
        clc
        adc acol
        cmp #40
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

; pet2f: a byte of a field (PETSCII, | { } as ASCII's) to its font code
pet2f:  cmp #$7B
        bcc :+
        cmp #$7E
        bcs :+
        adc #G_LBR-$7B
        rts
:       cmp #$20
        bcc @q
        cmp #$40
        bcc @o80                ; $20-$3F: space, digits, signs
        beq @at
        cmp #$5B
        bcc @o80                ; $41-$5A: a-z
        cmp #$60
        bcc @a40                ; $5B-$5F: [ \ ] ^ _ (the pound sign as \)
        cmp #$C1
        bcc @q
        cmp #$DB
        bcs @q
        sec                     ; $C1-$DA: A-Z
        sbc #$40
        rts
@o80:   ora #$80
        rts
@at:    lda #$80
        rts
@a40:   clc
        adc #$40
        rts
@q:     lda #CH_QUEST
        rts

; pdec8: A (0-255) in decimal
pdec8:  sta tt
        lda #0
        sta tt+1
; pdec16: tt (0-65535) in decimal
pdec16: ldx #4
        lda #0
        sta pd_on
@d:     ldy #0                  ; the digit: tt / 10^x
@s:     lda tt
        sec
        sbc p10_lo,x
        pha
        lda tt+1
        sbc p10_hi,x
        bcc @e
        sta tt+1
        pla
        sta tt
        iny
        bne @s
@e:     pla
        tya
        bne :+
        cpx #0
        beq :+
        ldy pd_on
        beq @z
:       ora #'0'
        jsr putch
        inc pd_on
@z:     dex
        bpl @d
        rts
p10_lo: .byte <1, <10, <100, <1000, <10000
p10_hi: .byte >1, >10, >100, >1000, >10000

; phex: A in hex
phex:   pha
        lsr a
        lsr a
        lsr a
        lsr a
        jsr @n
        pla
        and #$0F
@n:     cmp #10
        bcc :+
        adc #6
:       adc #'0'
        jmp putch

        .include "lineed.inc"   ; typing a line (the fields)

PORTS_JOY = 1
        .include "ports.inc"

        .segment "HICODE"
        .include "regex.inc"    ; the engine

; ---------------------------------------------------------------------------
; Files: a test set, NAME.RX (SEQ): the pattern, the lines, each a CR

; take_args: the command line (SHELL.md, Arguments): REGEX ["]NAME["]
; [/Dn] -> nbuf, nlen (0: none); /Dn the drive, adrive (0: none) (CALC's)
take_args:
        lda #0
        sta nlen
        sta adrive
        lda BUF                 ; run from BASIC: none
        bmi @r
        ldy COUNT
:       lda BUF,y               ; spaces
        cmp #' '
        bne :+
        iny
        bne :-
:       ldx #0
        cmp #'"'
        bne @plain
        iny
:       lda BUF,y               ; "NAME"
        beq @got
        cmp #'"'
        beq @got
        jsr @add
        iny
        bne :-
@plain: lda BUF,y               ; NAME up to a space or a comma
        beq @got
        cmp #' '
        beq @got
        cmp #','
        beq @got
        cmp #'/'
        beq @got
        jsr @add
        iny
        bne @plain
@got:   stx nlen
@sl:    lda BUF,y               ; then /Dn: the drive
        beq @r
        iny
        cmp #'/'
        bne @sl
        lda BUF,y
        cmp #'D'
        bne @sl
        iny
        ldx #0
@dig:   lda BUF,y
        sec
        sbc #'0'
        cmp #10
        bcs @dn
        sta tc
        txa                     ; X * 10 + the digit
        asl a
        sta tt
        asl a
        asl a
        clc
        adc tt
        adc tc
        tax
        iny
        bne @dig
@dn:    cpx #8                  ; 8-30
        bcc @r
        cpx #31
        bcs @r
        stx adrive
@r:     rts
@add:   cpx #NAME_MAX
        bcs :+
        sta nbuf,x
        inx
:       rts

; name_key: a key while the name is typed: RETURN saves or loads, STOP
; cancels, DEL takes a character out (CALC's)
name_key:
        jsr @k
        jmp draw_status
@k:     lda kc
        cmp #KEY_RETURN
        beq @go
        cmp #KEY_STOP
        beq @cancel
        cmp #KEY_DEL
        beq @del
        cmp #$C1                ; shifted letters: as the plain ones
        bcc :+
        cmp #$DB
        bcs @r
        and #$7F
:       cmp #$20
        bcc @r
        cmp #$60
        bcs @r
        cmp #'"'
        beq @r
        cmp #','
        beq @r
        ldx nfresh              ; the first character: a new name
        beq :+
        ldx #0
        stx nlen
        stx nfresh
:       ldx nlen
        cpx #NAME_MAX
        bcs @r
        sta nbuf,x
        inc nlen
@r:     rts
@del:   lda #0
        sta nfresh
        lda nlen
        beq @r
        dec nlen
        rts
@cancel:
        lda #0
        sta nmode
        rts
@go:    lda nlen
        beq @cancel
        ldx nmode
        lda #0
        sta nmode
        cpx #1
        beq :+
        jmp do_load
:       jmp do_save

; name_status: the status line while the name is typed
name_status:
        lda #<txt_saveas
        ldy #>txt_saveas
        ldx nmode
        cpx #1
        beq :+
        lda #<txt_loadfrom
        ldy #>txt_loadfrom
:       jsr pr
        ldy #0
:       cpy nlen
        beq :+
        lda nbuf,y
        jsr putch
        iny
        bne :-
:       lda c_sel
        sta pcol
        lda #' '
        jmp putch

; add_ext: a name without a point: .RX put after it
add_ext:
        ldx nlen
        beq @r
:       lda nbuf-1,x
        cmp #'.'
        beq @r
        dex
        bne :-
        ldx nlen
        cpx #NAME_MAX-2
        bcs @r
        lda #'.'
        sta nbuf,x
        lda #'R'
        sta nbuf+1,x
        lda #'X'
        sta nbuf+2,x
        inx
        inx
        inx
        stx nlen
@r:     rts

; do_save: the pattern and the lines to NAME.RX (scratched first)
do_save:
        jsr add_ext
        lda #'S'                ; "S0:NAME"
        sta cmdbuf
        ldx #1
        jsr name_at
        ldx #<cmdbuf
        ldy #>cmdbuf
        jsr SETNAM
        jsr cmd_open
        bcs @r
        jsr read_status
        bcc :+
        jmp file_fail
:       ldx #0                  ; "0:NAME,S,W"
        jsr name_at
        tax
        ldy #0
:       lda txt_sw,y
        sta cmdbuf,x
        inx
        iny
        cpy #4
        bne :-
        txa
        ldx #<cmdbuf
        ldy #>cmdbuf
        jsr SETNAM
        jsr file_open
        bcs @r
        ldx #LF_FILE
        jsr CHKOUT
        bcs @kerr
        lda #0
        sta dl
@f:     ldx dl                  ; each field and a CR
        lda fb_lo,x
        sta zp
        lda fb_hi,x
        sta zp+1
        ldy #0
:       tya
        cmp flen,x
        bcs :+
        lda (zp),y
        jsr CHROUT
        iny
        ldx dl
        jmp :-
:       lda #$0D
        jsr CHROUT
        inc dl
        lda dl
        cmp #NFIELDS
        bne @f
        jsr close_file
        bcs @r
        lda #<txt_saved
        ldy #>txt_saved
        jmp msg_name
@kerr:  jsr read_status
        jmp file_fail
@r:     rts

; do_load: NAME.RX read into the fields (a line at most FLEN long, the
; rest of it left out; fields not in the file empty)
do_load:
        jsr add_ext
        lda #0
        jsr SETNAM
        jsr cmd_open
        bcc :+
        rts
:
        ldx #0                  ; "0:NAME"
        jsr name_at
        ldx #<cmdbuf
        ldy #>cmdbuf
        jsr SETNAM
        jsr file_open
        bcs @r
        ldx #LF_FILE
        jsr CHKIN
        bcs @kerr
        ldx #NFIELDS-1          ; all empty
        lda #0
:       sta flen,x
        dex
        bpl :-
        sta dl                  ; the field read into
@rd:    jsr CHRIN
        sta tc
        jsr READST
        sta tt
        and #$BF                ; anything but the end: an error
        bne @kerr
        lda tc                  ; (at the end: its last byte)
        cmp #$0D
        bne @ch
        inc dl
        lda dl
        cmp #NFIELDS
        bcs @end
        bcc @nx
@ch:    ldx dl
        ldy flen,x
        cpy #FLEN
        bcs @nx
        pha
        lda fb_lo,x
        sta zp
        lda fb_hi,x
        sta zp+1
        pla
        sta (zp),y
        inc flen,x
@nx:    lda tt
        beq @rd
@end:   jsr close_file
        bcs @r
        lda #0
        sta focus
        jsr focus_set
        inc pdirty
        jsr draw_screen
        lda #<txt_loaded
        ldy #>txt_loaded
        jmp msg_name
@kerr:  jsr read_status
        jmp file_fail
@r:     rts

; msg_name: the text A/Y and the name on the status line
msg_name:
        sta zq
        sty zq+1
        ldy #0
        ldx #0
:       lda (zq),y
        beq :+
        sta stbuf,x
        inx
        iny
        bne :-
:       ldy #0
:       cpy nlen
        beq :+
        lda nbuf,y
        sta stbuf,x
        inx
        iny
        bne :-
:       lda #0
        sta stbuf,x
msg:    lda #1
        sta msg_on
        jmp draw_status

; file_open: the file (SETNAM done) opened on LF_FILE, the drive asked;
; carry set: not (the message set, the channels closed)
file_open:
        lda #LF_FILE
        ldx drive
        ldy #LF_FILE
        jsr SETLFS
        jsr OPEN
        bcs :+
        jsr read_status
        bcs file_fail
        rts
:       jsr read_status
; file_fail: the file and the command channel closed (the message is the
; drive's)
file_fail:
        jsr CLRCHN
        lda #LF_FILE
        jsr CLOSE
        jsr cmd_close
        sec
        rts

; close_file: the file closed, the drive's answer read; carry set when
; it is an error
close_file:
        jsr CLRCHN
        lda #LF_FILE
        jsr CLOSE
        jsr read_status
        php
        jsr cmd_close
        plp
        rts

; name_at: "0:" and the name (nbuf, nlen) into cmdbuf from X (a colon in
; the name, a path: the name alone); A = the length
name_at:
        ldy #0
:       cpy nlen
        beq :+
        lda nbuf,y
        iny
        cmp #':'
        bne :-
        ldy #0
        beq @name
:       lda #'0'
        sta cmdbuf,x
        inx
        lda #':'
        sta cmdbuf,x
        inx
        ldy #0
@name:  cpy nlen
        beq :+
        lda nbuf,y
        sta cmdbuf,x
        inx
        iny
        bne @name
:       txa
        rts

; cmd_open: channel 15 opened (the name set before); carry set: no drive
cmd_open:
        lda #LF_CMD
        ldx drive
        ldy #15
        jsr SETLFS
        jsr OPEN
        bcs nodev
        jsr READST
        bmi nodev
        clc
        rts

cmd_close:
        jsr CLRCHN
        lda #LF_CMD
        jmp CLOSE

; read_status: the drive's answer into stbuf (0 at its end); A its
; number; carry set when it is an error (20 or more: the message is
; the answer; no drive: NO DRIVE)
read_status:
        ldx #LF_CMD
        jsr CHKIN
        bcs nodev
        ldy #0
@rd:    sty st_y
        jsr CHRIN
        ldy st_y
        cmp #$0D
        beq @end
        cpy #38
        bcs :+
        sta stbuf,y
        iny
:       sty st_y
        jsr READST
        ldy st_y
        and #$80
        bne nodev
        jsr READST
        ldy st_y
        and #$40
        beq @rd
@end:   lda #0
        sta stbuf,y
        jsr CLRCHN
        lda stbuf               ; "nn,..." -> nn
        and #$0F
        asl a
        sta st_y
        asl a
        asl a
        adc st_y
        sta st_y
        lda stbuf+1
        and #$0F
        adc st_y
        cmp #20
        bcc :+
        pha
        jsr msg
        pla
        sec
:       rts
nodev:  jsr cmd_close
        ldx #0
:       lda txt_nodrive,x
        sta stbuf,x
        inx
        cpx #9
        bne :-
        jsr msg
        lda #99
        sec
        rts

; ---------------------------------------------------------------------------
; Texts and tables

        .segment "RODATA"
txt_title:   .byte "REGEX  V", REGEX_VERSION, 0
txt_plab:    .byte 6, "PATTERN", 1, 0
txt_llab:    .byte 6, "LINES", 1, "   ", 2, "MATCH", 1, " ", 3, "GROUP 1", 1, " ", 4, "GROUP 2", 1, " ", 5, "GROUP 3", 1, 0
txt_help1:   .byte "~F~1 HELP ~F~3 EXAMPLE ~F~5 PROG ~C~=~D DARK ~S~T~O~P", 0
txt_help2:   .byte "~C~=~O LOAD ~C~=~S SAVE  ~C~R~S~R LINES  ~C~L~R EMPTY", 0
txt_groups:  .byte ", PROGRAM ", 0
txt_bytes:   .byte " BYTES (F5)", 0
txt_gr:      .byte "GROUPS ", 0
txt_none:    .byte "NO MATCH", 0
txt_tsteps:  .byte "TOO MANY STEPS", 0
txt_tdeep:   .byte "TOO DEEP (THE STACK)", 0
txt_lo:      .byte <txt_tsteps, <txt_tdeep
txt_hi:      .byte >txt_tsteps, >txt_tdeep
txt_spat:    .byte "ALL LINES: STEPS ", 0
txt_sline:   .byte "LINE ", 0
txt_steps:   .byte ": STEPS ", 0
txt_limit:   .byte " OF 5000", 0
txt_prog:    .byte "THE PROGRAM (DOCS/REGEX.MD), IN HEX:", 0
txt_saveas:  .byte "SAVE AS: ", 0
txt_loadfrom: .byte "LOAD: ", 0
txt_saved:   .byte "SAVED ", 0
txt_loaded:  .byte "LOADED ", 0
txt_nodrive: .byte "NO DRIVE", 0
txt_sw:      .byte ",S,W"

; the errors (RXE_*)
.define ERRS e_paren, e_unpar, e_repeat, e_multi, e_class, e_range, e_esc, e_groups, e_long, e_depth, e_minmax, e_ref
err_lo: .lobytes ERRS
err_hi: .hibytes ERRS
e_paren:  .byte "MISSING )", 0
e_unpar:  .byte ") NOT OPENED", 0
e_repeat: .byte "NOTHING TO REPEAT", 0
e_multi:  .byte "A REPEAT REPEATED", 0
e_class:  .byte "MISSING ]", 0
e_range:  .byte "A RANGE BACKWARDS", 0
e_esc:    .byte "\ WHAT?", 0
e_groups: .byte "MORE THAN 9 GROUPS", 0
e_long:   .byte "TOO LONG", 0
e_depth:  .byte "NESTED TOO DEEP", 0
e_minmax: .byte "{N,M}: M LESS THAN N", 0
e_ref:    .byte "NO SUCH GROUP", 0

; F1: the syntax and the keys, a row each (two 0s end it)
txt_syntax:
        .byte 6, "PATTERNS", 1, "  (docs/REGEX.md)", 0
        .byte " .         any character", 0
        .byte " [abc] [a-z] [^a-z]   a class", 0
        .byte " \d \w \s  digit, word char, space", 0
        .byte " \D \W \S  not one;  \b \B  word edge", 0
        .byte " ^ $       start, end of the line", 0
        .byte " * + ?     0+, 1+, 0-1 times", 0
        .byte " {n} {n,} {n,m}  n, n+, n-m times", 0
        .byte "           ? after a repeat: lazy", 0
        .byte " a|b       a or b", 0
        .byte " (...)     a group (1-9); (?:...)", 0
        .byte " \1-\9     a group's text again", 0
        .byte " \. \*     a sign as itself", 0
        .byte " ", 0
        .byte 6, "TYPING", 1, "  \ the pound key, ^ the up arrow", 0
        .byte "  | ~S~H~I~F~T ~-   { } ~S~H~I~F~T ~@, ~S~H~I~F~T ~*", 0
        .byte " ", 0
        .byte 6, "KEYS", 1, "  ~C~R~S~R up, down: pattern, lines", 0
        .byte "  ~R~E~T~U~R~N next line   ~C~L~R empty it", 0
        .byte "  ~F~3 next example     ~F~5 the program", 0
        .byte "  ~C~=~O ~C~=~S load, save a set (.RX)", 0
        .byte "  ~C~=~D light, dark   ~S~T~O~P ~C~=~Q quit", 0
        .byte 0, 0

; the example patterns (F3), PETSCII
ex_pat:
ex0:    pet "[a-z]+at"
        .byte 0
ex1:    pet "(\d+)-(\d+)-(\d+)"
        .byte 0
ex2:    pet "(\w+)@(\w+)\.(\w+)"
        .byte 0
ex3:    pet "colou?r"
        .byte 0
ex4:    pet "\b\w"
        .byte $7B
        pet "4"
        .byte $7D
        pet "\b"
        .byte 0
ex5:    pet "(a*)*b"
        .byte 0
ex6:    pet "(foo"
        .byte $7C
        pet "bar)\((\w*)\)"
        .byte 0
ex7:    pet "^(\w+) (\w+)"
        .byte 0
ex8:    pet "(\d\d):(\d\d)"
        .byte 0
ex9:    pet "(a"
        .byte $7C
        pet "ab)(c"
        .byte $7C
        pet "bcd)"
        .byte 0
ex_at:  .byte ex0-ex_pat, ex1-ex_pat, ex2-ex_pat, ex3-ex_pat, ex4-ex_pat
        .byte ex5-ex_pat, ex6-ex_pat, ex7-ex_pat, ex8-ex_pat, ex9-ex_pat
NEX = * - ex_at

; the lines as shipped, PETSCII, a 0 after each
ex_lines:
        pet "the cat sat on the mat"
        .byte 0
        pet "today: 2026-12-14, 10:30"
        .byte 0
        pet "write to user@example.com"
        .byte 0
        pet "color or colour, not colouur"
        .byte 0
        pet "x = foo(bar) + bar(42)"
        .byte 0
        pet "aaaaaaaaaaaaaaaaaaaaaaaac"
        .byte 0
        pet "Commodore 64, the SID"
        .byte 0
        pet "abcd and abcbcd"
        .byte 0

; the glyphs { | } (ink set)
glyph_bits:
        .byte %00001110, %00011000, %00011000, %01110000, %00011000, %00011000, %00001110, %00000000
        .byte %00011000, %00011000, %00011000, %00000000, %00011000, %00011000, %00011000, %00000000
        .byte %01110000, %00011000, %00011000, %00001110, %00011000, %00011000, %01110000, %00000000

row_lo: .repeat 25, i
        .byte <(SCREEN + i*40)
        .endrep
row_hi: .repeat 25, i
        .byte >(SCREEN + i*40)
        .endrep
; the fields: their buffers, their rows
fb_lo:  .repeat NFIELDS, i
        .byte <(fbuf + i*FSIZE)
        .endrep
fb_hi:  .repeat NFIELDS, i
        .byte >(fbuf + i*FSIZE)
        .endrep
frow:   .byte ROW_PAT
        .repeat NLINES, i
        .byte ROW_LINE + 2*i
        .endrep
rs_off: .repeat NLINES, i
        .byte i*RX_NCAP
        .endrep

; ---------------------------------------------------------------------------
; The font: chars14_mac at $2000 (regex.cfg), where the VIC sees RAM
        .segment "FONT"
font:   .incbin "chars14_mac.bin", 0, $7C0
        .assert font = $2000, error, "the font must be at $2000"
FONT_MEM = <($10 | ((font >> 10) & $0E))

; ---------------------------------------------------------------------------
; The variables

        .segment "BSS"
fbuf:      .res NFIELDS*FSIZE   ; the pattern, the lines
flen:      .res NFIELDS
focus:     .res 1               ; the field typed into (0 the pattern)
pdirty:    .res 1               ; the pattern to compile
ldirty:    .res NLINES          ; the lines to match
pat_ok:    .res 1               ; 1: compiled
perr:      .res 1               ; not: the error, where
pepos:     .res 1
pbytes:    .res 1               ; the program's bytes
res_st:    .res NLINES          ; a line's result: 0 none, 1 a match, 2 too
                                ;  many steps, 3 too deep, $FE not yet
res_slo:   .res NLINES          ; its steps
res_shi:   .res NLINES
res_slot:  .res NLINES*RX_NCAP  ; its match and groups
exn:       .res 1               ; the example pattern shown
overlay:   .res 1               ; the help or the program shown
li:        .res 1
frame:     .res 1
drive:     .res 1
msg_on:    .res 1               ; a message on the status line (stbuf)
c_ink:     .res 1               ; the theme's colours (thm_set)
c_frame:   .res 1
c_paper:   .res 1
c_btn:     .res 1
c_key:     .res 1
c_edit:    .res 1
c_sel:     .res 1               ; the match
c_g1:      .res 1               ; groups 1-3
c_g2:      .res 1
c_g3:      .res 1
c_cur:     .res 1               ; the cursor
dark:      .res 1               ; 1: the dark theme
kc:        .res 1               ; the key
df:        .res 1
dr:        .res 1
dg:        .res 1
dl:        .res 1
dp_i:      .res 1
pp_col:    .res 1
pd_on:     .res 1
dsi:       .res 1
dlen:      .res 1
pp_y:      .res 1
tt:        .res 4
tc:        .res 1
cx:        .res 1
acol:      .res 1
pcol:      .res 1
pc_y:      .res 1
mb_prev:   .res 1
pc_t:      .res 1               ; (ports.inc)
pc_w:      .res 1
nbuf:      .res NAME_MAX        ; the file's name
nlen:      .res 1
adrive:    .res 1
nmode:     .res 1               ; the name asked for: 1 to save, 2 to load
nfresh:    .res 1               ; the name offered (a key replaces it)
cmdbuf:    .res NAME_MAX + 8
stbuf:     .res 40              ; the drive's answer, a message
st_y:      .res 1
        .segment "CODE"
