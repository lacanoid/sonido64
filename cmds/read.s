; ===========================================================================
; read - a text reader, "sort of like more or less" (docs/READ.md)
;
;   READ ["]NAME["] [,S|,U|,P] [/Dn]  the text NAME (PETSCII, SEQ, USR or
;                         PRG) on drive n (Minibench gives it for a file
;                         on another drive than READ's own)
;   READ                  the file chooser first (cancelled: back)
;
; CHECKLIST's reading parts without the checklist: the chars14_mac skin,
; the title bar (the version, the file's name, the feedback corner), the
; button bar (OPEN EDIT QUIT, / and <- small), the text with the scroll
; bar, the mouse (1351, port 1), the keys, the file chooser, the status
; line. Long lines wrap on words: at 40 columns when the text fits on one
; screen, else at 38 (column 0 a margin, 39 the scroll bar).
;
; Keys as more and less: SPACE, F7 a page on; F1, B a page back; CRSR
; down/up a row; HOME the top; CLR (SHIFT + HOME) the end; / or C= + F
; find (typed on the status line, RETURN: case does not matter), N the
; next match; O, F3, C= + O another file (the chooser: CHOOSE run through
; xdos64's swap when it can, common/chooseswap.inc, READ waiting in the
; REU to R_BASE, the text above it left alone by CHOOSE; else READ's
; own, common/chooser.inc); E EDIT: txed64 on
; the same file: with xdos64 and an REU READ waits there meanwhile (+W,
; docs/XDOS.md, Swapping a program out to the REU) and comes back to the
; same place, the file read again; else through the launcher, going back
; to the shell READ was started from; Q, RUN/STOP, C= + Q or the close
; box: back to the shell.
;
; A small subset of Markdown, in a file whose name ends in .MD: "# " and
; "## " headings (the text, then a rule as CHECKLIST draws a heading's),
; "- " and "* " bullets, **bold** and `code` (the C64 has no backtick:
; SHIFT + * is the mark, and tools/asc2pet.py makes ` that) in colours,
; the marks hidden, and [text](FILE) links: the text in the link colour,
; (FILE) hidden. CRSR right / left choose the next / previous link (lit),
; RETURN (or a click on a link) opens it, from the same drive; <- goes
; back to the file before, at the same place (4 deep). In any text a line
; of "---" or "===" is drawn as a rule, as in CHECKLIST.
;
; The text is kept as it was read, from TXT up to TXT_END ($CBFF: BASIC's
; ROM switched out while READ runs), a CR after it; a table of rows
; (R_BASE: each row's start, its flags) is made from it after reading. A
; text longer than memory: its first part, to the last whole line, and
; the status line says so.
; ===========================================================================

        .include "sys.inc"
        .import __BSS_RUN__, __BSS_SIZE__
        .import __LAUNCH_LOAD__, __LAUNCH_RUN__, __LAUNCH_SIZE__
        .include "proginfo.inc"
ULT_XDOS = 1                    ; (xdos64's stub: sw_run, for EDIT)
        .include "ultapi.inc"
THEME_MODES = 3                 ; light and dark (theme.inc)
        .include "theme.inc"
GLYPHS_FONT = 0                 ; chars14_mac (docs/FONT.md), the gui64 look
        .include "font.inc"     ; (fcode; glyphs.inc)

.define READ_VERSION "0.14"

SCREEN  = $0400
COLRAM  = $D800
VIC_CTRL1  = $D011              ; bit 7: the raster's bit 8
VIC_RASTER = $D012
VIC_MEMSETUP = $D018            ; the screen and character set's places
VIC_IRR    = $D019
VIC_IMR    = $D01A
VIC_BORDER = $D020
VIC_BG0    = $D021
CIA1_PRA   = $DC00              ; (ports.inc: CIA1_PRB)
CIA1_ICR   = $DC0D
SPR_DATA   = $27C0              ; the pointer's sprite (ports.inc)
CH_BLOCK   = $A0                ; a paper cell
IRQ_LINE   = 251                ; below the text (PAL and NTSC)
RAM_IO     = $36                ; R6510: RAM at $A000-$BFFF, I/O, the KERNAL

; the text's colours (paper), by the theme's mode
.if THEME_IS_DARK
COL_LINK = 4                    ; purple: a link
.else
COL_LINK = 14                   ; light blue: a link
.endif
COL_BOLD = COL_ON               ; **bold**
COL_CODE = COL_BTN              ; `code`
COL_HIT  = COL_SEL              ; a match found, the link chosen

KEY_RETURN = $0D
KEY_DEL   = $14
KEY_STOP  = $03
KEY_DOWN  = $11
KEY_UP    = $91
KEY_RIGHT = $1D
KEY_LEFT  = $9D
KEY_HOME  = $13
KEY_CLR   = $93                 ; SHIFT + HOME
KEY_F1    = $85
KEY_F3    = $86
KEY_F7    = $88
KEY_CBM_Q = $AB                 ; C= + Q, as GETIN gives it
KEY_CBM_O = $B9                 ; C= + O
KEY_CBM_F = $BB                 ; C= + F
KEY_CLOSE = $FF                 ; (the close box clicked)
KEY_LARR  = $5F                 ; the back arrow

PET_UNDER = $A4                 ; the underscore (C= + @; ASCII "_")
CH_LARR   = $9F                 ; the back arrow's code (pet2f: $5F + $40),
                                ;  the ROM's arrow drawn there (FONT)
CH_BULLETG = $E4                ; a bullet (a spare code, drawn in FONT)
CH_BLANK  = $E5                 ; chars14_mac's "_" (its $9F), moved here

BAR_ROW  = 1                    ; the buttons
L_ROW    = 2                    ; the text: rows 2-23
L_ROWS   = 22
SB_COL   = 39                   ; the scroll bar
SB_TRACK = L_ROWS-2
SB_DELAY = 20                   ; frames before a held arrow repeats
SB_REP   = 3                    ;  then a step every 3 frames
STA_ROW  = 24
MSG_TIME = 150                  ; frames a message stays
MSG_LONG = 250                  ;  an error

; the rows: MAXR of them, three tables (each row's start, low and high,
; and its flags) from R_BASE; the text from TXT to TXT_END
MAXR     = $0600                ; (a multiple of 256)
R_BASE   = $5600                ; ($5500 before the short names of folders, $5300 before 0.14: C:, ACC: ...; $5200 before 0.13: home's HELP; $5100 before 0.07: CRSR right; $4F00 before 0.05, the swap's chooser;
                                ;  $4E00 before 0.03, the wheel)
TXT      = R_BASE + 3*MAXR      ; $6800: 25 KB of text
TXT_END  = $CBFF                ; (the CR after the text at most here)

; a row's flags
ST_BOLD  = $01                  ; the state where the row starts:
ST_CODE  = $02                  ;  in **bold**, in `code`, in a link's
ST_LINK  = $04                  ;  [text]
F_KIND   = $18                  ; the row's kind (2 bits):
K_TEXT   = $00                  ;  text
K_RULE   = $08                  ;  a line of "-": a rule
K_RULE2  = $10                  ;  a line of "=": a double rule
K_UNDER  = $18                  ;  a "#" heading's rule (bit 0: double)
F_CONT   = $20                  ; the row goes on from the one before
F_BULLET = $40                  ; a bullet's first row
F_INDENT = $80                  ; a bullet's next rows

HL_NONE  = 0                    ; what is lit (hl_a to hl_b): nothing,
HL_FOUND = 1                    ;  a match,
HL_LINK  = 2                    ;  a link ([ to after ")")

LF_FILE  = 2                    ; logical file and secondary address
LF_CMD   = 15
NAME_MAX = 16
LINK_MAX = 30                   ; a link's target: characters at most
SRCH_MAX = 30                   ; a search: characters at most
BS_N     = 4                    ; files to go back to

        .segment "ZEROPAGE"     ; $22-$29: lent to the chooser while it runs
ch_p:   .res 2
ch_q:   .res 2
ch_t:   .res 2
ch_c:   .res 2
cp = ch_p                       ; a text
dp = ch_q                       ; the screen
ep = ch_t                       ;  and its colour RAM
lp = ch_c                       ; (a name, the search)

        .segment "ZPX": zeropage ; $57-$5C
tp:     .res 2                  ; the text
rp:     .res 2                  ; the rows' tables
qp:     .res 2                  ; (is_link, search)

        .segment "LOADADDR"
        .word $0801

        .include "read.r64.inc"           ; (its resource lines: an app, READ.R64)
        .segment "EXEHDR"               ; 10 SYS ..., then the letters
        prog_info "+PNCEIDAGKJHW #TBEI"

        .segment "CODE"

start:  lda #<__BSS_RUN__       ; the variables 0
        sta cp
        lda #>__BSS_RUN__
        sta cp+1
        ldx #>__BSS_SIZE__+1
        ldy #0
        tya
:       sta (cp),y
        iny
        bne :-
        inc cp+1
        dex
        bne :-
        jsr sys_init            ; (app.inc: the machine kept, given back
                                ;  by sys_quit)
        jsr take_args           ; (BUF first: nothing else has used it)
        lda FA                  ; the drive we came from, 8 if lower
        cmp #8
        bcs :+
        lda #8
:       sta drive
        sta mydrv
        jsr fc_find             ; (0.81) the file API: the library or the stub
        lda adrive              ; /Dn given: the text's drive
        beq :+
        sta drive
:       lda #RAM_IO             ; the RAM under BASIC: the text's
        sta R6510
        lda #$80                ; SHIFT + C= does not switch the font
        sta MODE
        lda #0
        sta NDX
        lda #FONT_MEM           ; the screen at $0400, the font (chars14_mac)
        sta VIC_MEMSETUP
        lda #COL_INK            ; the ink (the font: a set bit is paper)
        sta VIC_BG0
        lda #0
        sta VIC_SPREN
        lda #38
        sta wid
        lda #1
        sta x0
        jsr irq_on
        lda frame               ; a frame later: the POT values settled
:       cmp frame
        beq :-
        jsr mouse_init
        jsr draw_screen
        lda flen                ; a name given: that text
        beq @ask
        jsr doc_open
        bcs loop
        jsr doc_read
        jmp loop
@ask:   jsr k_open              ; none: the chooser (cancelled: back)
        bcc loop
        jmp quit

; the main loop, once a frame: the mouse, the keys, the screen
loop:   jsr tick
        bcc :+
        jsr click
        jmp loop
:       lda redraw              ; (the scroll bar moved the text)
        beq :+
        jsr draw_text
:       lda wheel               ; the wheel: 3 rows a notch
        beq :+
        jsr k_wheel
:       jsr msg_tick
        jsr GETIN
.ifdef FEEDBACK
        jsr fb_key              ; C= + B, a click on the @: feedback
.endif
        beq loop
        jsr do_key
        jmp loop

; do_key: the key A, if it is one of ours
do_key: ldx #NKEYS-1
:       cmp keys,x
        beq @do
        dex
        bpl :-
        rts                     ; not ours (the 1351's button): nothing
@do:    txa
        asl a
        tax
        lda key_acts+1,x
        pha
        lda key_acts,x
        pha
        rts

key_acts:
        .word k_down-1, k_up-1, k_pgdn-1, k_pgdn-1, k_pgup-1, k_pgup-1
        .word k_home-1, k_end-1, k_find-1, k_find-1, k_next-1
        .word k_open-1, k_open-1, k_open-1, k_edit-1
        .word k_quit-1, k_quit-1, k_quit-1, k_quit-1
        .word k_lnext-1, k_lprev-1, k_return-1, k_back-1

; ---------------------------------------------------------------------------
; Moving: top is the first row shown (16 bits), maxtop the highest

k_down: lda top
        clc
        adc #1
        tax
        lda top+1
        adc #0
        jmp set_top
k_up:   lda top
        sec
        sbc #1
        tax
        lda top+1
        sbc #0
        bcs set_top
        rts
k_pgdn: lda top
        clc
        adc #L_ROWS-1
        tax
        lda top+1
        adc #0
        jmp set_top
k_pgup: lda top
        sec
        sbc #L_ROWS-1
        tax
        lda top+1
        sbc #0
        bcs set_top
k_home: ldx #0
        txa
        beq set_top

k_end:  ldx maxtop
        lda maxtop+1
; set_top: the top = A/X (high/low), not past maxtop; drawn when it moved
set_top:
        cmp maxtop+1
        bcc @ok
        bne @max
        cpx maxtop
        bcc @ok
@max:   ldx maxtop
        lda maxtop+1
@ok:    cpx top
        bne :+
        cmp top+1
        beq @r
:       stx top
        sta top+1
        jmp draw_text
@r:     rts

; show_row: row rw on the screen: when it is not, the top moved to show it
; two rows below the top (carry set: moved, drawn)
show_row:
        lda rw+1                ; above the top?
        cmp top+1
        bcc @move
        bne :+
        lda rw
        cmp top
        bcc @move
:       lda top                 ; below the last row shown?
        clc
        adc #L_ROWS
        tax
        lda top+1
        adc #0
        cmp rw+1
        bcc @move
        bne @in
        cpx rw
        beq @move
        bcc @move
@in:    clc
        rts
@move:  lda rw
        sec
        sbc #2
        tax
        lda rw+1
        sbc #0
        bcs :+
        lda #0
        tax
:       jsr set_top
        sec
        rts

; ---------------------------------------------------------------------------
; Finding: / types the text on the status line, N the next match

k_find: lda nr
        ora nr+1
        bne :+
        rts
:       lda #fbyte('/')         ; the prompt, the text as last typed
        sta msg_txt
        lda #fbyte(' ')
        sta msg_txt+1
        lda slen
        sta le_len
        lda #SRCH_MAX
        sta le_max
        jsr le_init             ; (LE_BUF: sbuf)
@draw:  jsr find_draw
@w:     jsr tick
        bcs @cancel
        jsr GETIN
        beq @w
        cmp #KEY_RETURN
        beq @ok
        cmp #KEY_STOP
        beq @cancel
        jsr le_key              ; CRSR, HOME, DEL
        bcc @draw
        cmp #$A0                ; SHIFT + SPACE: a space
        bne :+
        lda #' '
:       jsr ed_ok
        bcc @w
        jsr le_type
        jmp @draw
@cancel:
        jmp status_back
@ok:    lda le_len
        sta slen
        beq @cancel
        lda #HL_NONE            ; from the top row shown
        sta hl_k
        jmp k_next

; find_draw: "/ " and the text typed on the status line, the cursor a
; paper cell
find_draw:
        ldy #0
:       cpy le_len
        bcs :+
        lda sbuf,y
        jsr pet2f
        sta msg_txt+2,y
        iny
        bne :-
:       lda #0
        sta msg_txt+2,y
        lda #COL_EDIT
        sta msg_col
        lda #0
        sta msg_t
        jsr msg_draw
        ldx le_pos              ; the cursor
        lda #COL_PAPER
        sta COLRAM+STA_ROW*40+3,x
        rts

; ed_ok: carry set when A may be typed: $20-$5A, $C1-$DA
ed_ok:  cmp #$20
        bcc @no
        cmp #$5B
        bcc @y
        cmp #$C1
        bcc @no
        cmp #$DB
        bcs @no
@y:     sec
        rts
@no:    clc
        rts

; k_next: N: the next match of the text found (sbuf, slen): from after the
; one lit, else from the top row shown; at the end, once more from the top
k_next: lda slen
        bne :+
        lda #<txt_nofind
        ldy #>txt_nofind
        jmp msg_e
:       lda #0
        sta wrapd
        lda hl_k
        cmp #HL_FOUND
        bne @top
        lda hl_a
        clc
        adc #1
        sta qp
        lda hl_a+1
        adc #0
        sta qp+1
        jmp @go
@top:   lda top
        sta rw
        lda top+1
        sta rw+1
        jsr row_addr
        lda rpt
        sta qp
        lda rpt+1
        sta qp+1
@go:    jsr search              ; qp: the match
        bcs @found
        lda wrapd
        bne @none
        inc wrapd
        lda #<TXT
        sta qp
        lda #>TXT
        sta qp+1
        jmp @go
@none:  lda #<txt_notfound
        ldy #>txt_notfound
        jmp msg_e
@found: lda qp
        sta hl_a
        clc
        adc slen
        sta hl_b
        lda qp+1
        sta hl_a+1
        adc #0
        sta hl_b+1
        lda #HL_FOUND
        sta hl_k
        jsr lit_show
        lda wrapd
        beq :+
        lda #<txt_wrapd
        ldy #>txt_wrapd
        jmp msg
:       rts

; lit_show: what is lit (hl_a) on the screen, drawn
lit_show:
        lda hl_a
        sta qp
        lda hl_a+1
        sta qp+1
        jsr row_of
        jsr show_row
        bcs :+
        jmp draw_text
:       rts

; search: from qp to the text's end, sbuf (slen; case does not matter);
; carry set: found at qp
search:
@at:    lda qp+1                ; the end?
        cmp txt_e+1
        bcc :+
        bne @no
        lda qp
        cmp txt_e
        bcs @no
:       ldy #0
@cmp:   lda (qp),y
        jsr fold
        sta sr_c
        lda sbuf,y
        jsr fold
        cmp sr_c
        bne @nx
        iny
        cpy slen
        bcc @cmp
        sec
        rts
@nx:    inc qp
        bne @at
        inc qp+1
        bne @at
@no:    clc
        rts

; fold: a letter in either case as one: $C1-$DA and $61-$7A as $41-$5A
fold:   cmp #$C1
        bcc :+
        cmp #$DB
        bcs @r
        and #$7F
        rts
:       cmp #$61
        bcc @r
        cmp #$7B
        bcs @r
        sec
        sbc #$20
@r:     rts

; ---------------------------------------------------------------------------
; Links ([text](FILE), in a .MD file)

; k_lnext: CRSR right: the next link lit (from after the one lit, else
; from the top row shown)
k_lnext:
        jsr lk_from
        bcs @r
@at:    lda qp+1
        cmp txt_e+1
        bcc :+
        bne @none
        lda qp
        cmp txt_e
        bcs @none
:       jsr lk_try
        bcs lk_lit
        inc qp
        bne @at
        inc qp+1
        bne @at
@none:  lda #<txt_nomore
        ldy #>txt_nomore
        jmp msg
@r:     rts

; k_lprev: CRSR left: the link before (the one lit, else the first row
; after the screen)
k_lprev:
        jsr lk_from
        bcs @r
        lda hl_k
        cmp #HL_LINK
        bne @end
        lda hl_a                ; (lit: from its "[", not after it)
        sta qp
        lda hl_a+1
        sta qp+1
        jmp @back
@end:   lda top                 ; (none lit: from the screen's end)
        clc
        adc #L_ROWS
        sta rw
        lda top+1
        adc #0
        sta rw+1
        jsr row_addr
        lda rpt
        sta qp
        lda rpt+1
        sta qp+1
@back:  lda qp                  ; one back
        bne :+
        dec qp+1
:       dec qp
        lda qp+1
        cmp #>TXT
        bcc @none
        bne :+
        lda qp
        cmp #<TXT
        bcc @none
:       jsr lk_try
        bcc @back
        bcs lk_lit
@none:  lda #<txt_nomore
        ldy #>txt_nomore
        jmp msg
@r:     rts

; lk_lit: the link at qp (lk_try: its end) lit and shown
lk_lit: lda qp
        sta hl_a
        lda qp+1
        sta hl_a+1
        lda lk_end
        clc
        adc qp
        sta hl_b
        lda qp+1
        adc #0
        sta hl_b+1
        lda #HL_LINK
        sta hl_k
        jmp lit_show

; lk_from: qp = where to look for a link from: the link lit, else the top
; row shown; carry set: not a Markdown text (said)
lk_from:
        lda md
        bne :+
        lda #<txt_nomd
        ldy #>txt_nomd
        jsr msg
        sec
        rts
:       lda hl_k
        cmp #HL_LINK
        bne @top
        lda hl_a
        clc
        adc #1
        sta qp
        lda hl_a+1
        adc #0
        sta qp+1
        clc
        rts
@top:   lda top
        sta rw
        lda top+1
        sta rw+1
        jsr row_addr
        lda rpt
        sta qp
        lda rpt+1
        sta qp+1
        clc
        rts

; lk_try: carry set when qp is at a link's "[" (is_link at qp)
lk_try: ldy #0
        lda (qp),y
        cmp #'['
        bne @no
        lda tp
        pha
        lda tp+1
        pha
        lda qp
        sta tp
        lda qp+1
        sta tp+1
        jsr is_link
        pla
        sta tp+1
        pla
        sta tp
        rts
@no:    clc
        rts

; k_return: RETURN: the link lit, when on the screen; else the first link
; on the screen
k_return:
        lda md
        beq @none
        lda hl_k
        cmp #HL_LINK
        bne @first
        lda hl_a
        sta qp
        lda hl_a+1
        sta qp+1
        jsr row_of
        jsr on_screen
        bcs @first
        jmp open_link
@first: lda top                 ; the screen's end: (top + L_ROWS)'s start
        clc
        adc #L_ROWS
        sta rw
        lda top+1
        adc #0
        sta rw+1
        jsr row_addr
        lda rpt
        sta sr_e
        lda rpt+1
        sta sr_e+1
        lda top
        sta rw
        lda top+1
        sta rw+1
        jsr row_addr
        lda rpt
        sta qp
        lda rpt+1
        sta qp+1
@at:    lda qp+1
        cmp sr_e+1
        bcc :+
        bne @none
        lda qp
        cmp sr_e
        bcs @none
:       jsr lk_try
        bcc :+
        jmp open_link
:       inc qp
        bne @at
        inc qp+1
        bne @at
@none:  lda #<txt_nolink
        ldy #>txt_nolink
        jmp msg

; on_screen: carry clear when row rw is shown
on_screen:
        lda rw
        sec
        sbc top
        tax
        lda rw+1
        sbc top+1
        bne @no                 ; (above: negative, not 0)
        cpx #L_ROWS
        rts                     ; (carry clear: shown)
@no:    sec
        rts

; open_link: the link at qp opened ([text](FILE): FILE on the same drive);
; the file shown now kept to go back to (k_back)
open_link:
        lda qp
        sta tp
        lda qp+1
        sta tp+1
        jsr is_link             ; (lk_ts: the target's place, lk_tl long)
        bcc @r
        jsr cur_keep
        ldy lk_ts               ; the name: letters as file names have them
        ldx #0
:       lda (qp),y
        jsr name_ch
        cpx #NAME_MAX+LINK_MAX  ; (a path: up to the room there is)
        bcs :+
        sta fname,x
        inx
:       iny
        dec lk_tl
        bne :--
        stx flen
        lda #0                  ; its type: SEQ, USR, PRG, as it opens
        sta ftype
        jsr doc_open
        bcs @back
        jsr bs_push
        jmp doc_read
@back:  jmp cur_back
@r:     rts

; name_ch: a character of a name in the text as in a file name (shifted
; letters, $C1-$DA, as $41-$5A)
name_ch:
        cmp #$C1
        bcc :+
        cmp #$DB
        bcs :+
        and #$7F
:       rts

        .pushseg                ; (CODE is full: the icon, 0.86)
        .segment "HICODE"
; k_back: <-: the file before (the stack), at the place it was
k_back: ldx bs_n
        bne :+
        lda #<txt_noback
        ldy #>txt_noback
        jmp msg
:       jsr cur_keep
        ldx bs_n
        dex                     ; the last one in
        stx bs_i
        txa
        jsr bs_addr             ; (X: its name's place)
        ldy #0
:       lda bs_name,x
        sta fname,y
        inx
        iny
        cpy #NAME_MAX+LINK_MAX
        bne :-
        ldx bs_i
        lda bs_len,x
        sta flen
        lda bs_type,x
        sta ftype
        lda bs_drv,x
        sta drive
        jsr doc_open
        bcc :+
        jmp cur_back
:       dec bs_n
        jsr doc_read
        ldx bs_i                ; the place it was at
        lda bs_tlo,x
        tax
        ldy bs_i
        lda bs_thi,y
        jmp set_top
        .popseg

; bs_addr: X = A x (NAME_MAX+LINK_MAX), the name's place in bs_name
bs_addr:
        tax
        lda #0
:       dex
        bmi :+
        clc
        adc #NAME_MAX+LINK_MAX
        bne :-
:       tax
        rts

; bs_push: the file kept (kp_...) and its top on the stack (the oldest
; dropped when it is full)
bs_push:
        lda bs_n
        cmp #BS_N
        bcc @put
        ldx #0                  ; full: all down one
:       lda bs_name+NAME_MAX+LINK_MAX,x
        sta bs_name,x
        inx
        cpx #(BS_N-1)*(NAME_MAX+LINK_MAX)
        bne :-
        ldx #0
:       lda bs_len+1,x
        sta bs_len,x
        lda bs_type+1,x
        sta bs_type,x
        lda bs_drv+1,x
        sta bs_drv,x
        lda bs_tlo+1,x
        sta bs_tlo,x
        lda bs_thi+1,x
        sta bs_thi,x
        inx
        cpx #BS_N-1
        bne :-
        dec bs_n
@put:   lda bs_n
        sta bs_i
        jsr bs_addr
        ldy #0
:       lda kp_name,y
        sta bs_name,x
        inx
        iny
        cpy #NAME_MAX+LINK_MAX
        bne :-
        ldx bs_i
        lda kp_len
        sta bs_len,x
        lda kp_type
        sta bs_type,x
        lda kp_drv
        sta bs_drv,x
        lda kp_top
        sta bs_tlo,x
        lda kp_top+1
        sta bs_thi,x
        inc bs_n
        rts

; cur_keep: the file shown (its name, type, drive, top) kept in kp_...;
; cur_back: put back (a file that did not open)
cur_keep:
        ldx #NAME_MAX+LINK_MAX-1
:       lda fname,x
        sta kp_name,x
        dex
        bpl :-
        lda flen
        sta kp_len
        lda ftype
        sta kp_type
        lda drive
        sta kp_drv
        lda top
        sta kp_top
        lda top+1
        sta kp_top+1
        rts
cur_back:
        ldx #NAME_MAX+LINK_MAX-1
:       lda kp_name,x
        sta fname,x
        dex
        bpl :-
        lda kp_len
        sta flen
        lda kp_type
        sta ftype
        lda kp_drv
        sta drive
        rts

; ---------------------------------------------------------------------------
; The mouse

; tick: wait for the next frame; the pointer follows the mouse; a held
; button on the scroll bar scrolls. Carry set: a button pressed (mc_btn:
; MB_LEFT or MB_RIGHT) at mc_row, mc_col
tick:   lda frame
:       cmp frame
        beq :-
        jsr mouse_get
        jsr joy_keys
        lda mdx                 ; (mouse_get: the IRQ moved the pointer)
        ora mdy
        beq @still
        lda mouse_on
        bne @move
        inc mouse_on
        jsr pointer_on
@move:
@still: jsr wheel_poll           ; (the wheel: the loop scrolls)
        lda in_p1               ; the buttons: pressed now, not before
        and #MB_LEFT|MB_RIGHT
        tax
        eor mb_prev
        stx mb_prev
        and mb_prev
        beq @held
        ldx mouse_on
        beq @no
        and #MB_LEFT            ; (both: the left)
        bne :+
        lda #MB_RIGHT
:       sta mc_btn
        jsr mouse_cell
        sec
        rts
@held:  lda sb_m                ; held on the scroll bar
        beq @no
        lda mb_prev
        and #MB_LEFT
        bne :+
        sta sb_m                ; let go
        beq @no
:       jsr mouse_cell
        jsr sb_hold
@no:    clc
        rts

; click: a button pressed at mc_row, mc_col
click:  lda mc_btn
        cmp #MB_LEFT
        bne @r
        lda mc_row
        bne @rows
        lda mc_col              ; the close box
        bne @r
        lda #KEY_CLOSE
        jmp do_key
@rows:  cmp #BAR_ROW
        bne @text
        ldx mc_col
        lda bar_key,x           ; a button (0: none)
        beq @r
        jmp do_key
@text:  cmp #L_ROW
        bcc @r
        cmp #L_ROW+L_ROWS
        bcs @r
        sec
        sbc #L_ROW
        tay                     ; Y: the row on the screen
        ldx mc_col
        cpx #SB_COL
        bne @line
        lda maxtop
        ora maxtop+1
        beq @r
        jmp sb_press
@line:  lda md                  ; a link there?
        beq @r
        tya
        tax
        lda mc_col
        sta pr_col
        inc probe
        jsr draw_row
        dec probe
        lda pr_hit
        beq @r
        lda pr_at
        sta qp
        lda pr_at+1
        sta qp+1
        jmp open_link
@r:     rts

; ---------------------------------------------------------------------------
; Opening, editing, quitting

; k_quit: back to the shell
k_quit: jmp quit

; k_open: another text from the chooser (the one shown kept to go back
; to); carry set: cancelled
k_open: jsr choose
        bcs @r
        ldx ch_olen             ; its name
        beq @c
        cpx #NAME_MAX+LINK_MAX+1
        bcs @long
        jsr cur_keep
        ldx ch_olen
        stx flen
:       dex
        bmi :+
        lda ch_out,x
        sta fname,x
        jmp :-
:       lda ch_drive
        sta drive
        lda ch_type             ; its type
        sta ftype
        jsr doc_open
        bcs @fail
        lda kp_len              ; (none before: nothing to go back to)
        beq :+
        jsr bs_push
:       jsr doc_read
@c:     clc
@r:     rts
@fail:  jsr cur_back
        clc
        rts
@long:  lda #<txt_long
        ldy #>txt_long
        jsr msg_e
        clc
        rts

; choose: the file chooser; carry set: cancelled; ch_out, ch_olen,
; ch_drive, ch_type the file. CHOOSE through the swap, else our own. The
; screen drawn again
choose: jsr irq_off
        jsr cs_try              ; carry clear: CHOOSE ran (cs_no: cancelled)
        bcs @own
        lda cs_no
        lsr a
        jmp @set
@own:   lda drive
        sta ch_drive
        jsr chooser             ; (in our font: its skin is ours)
        bcs @set
        ldx ch_sel
        lda ch_t1,x
        sta ch_type
        clc
@set:   php
        lda #COL_INK
        sta VIC_BG0
        jsr irq_on              ; ours again (it put back the CIA's)
        lda frame
:       cmp frame
        beq :-
        jsr mouse_init
        lda #0
        sta mb_prev
        sta sb_m
        jsr draw_screen
        plp
        rts

; k_edit: E, EDIT: txed64 on the same file, run through the launcher as a
; shell runs a program (docs/SHELL.md): TXED64.R64 "NAME",T (/Dn when the
; file is on another drive than READ's), from READ's drive. READ is no
; shell: the shell that started READ (in KEEP) is the one txed64 goes back
; to when it quits. txed64 takes no line number: it opens at the top
k_edit: lda flen
        bne :+
        rts
:       ldy #0                  ; the command line
:       lda txt_txed,y
        beq :+
        sta BUF,y
        iny
        bne :-
:       sty k_len
        sty COUNT
        lda #' '
        sta BUF,y
        iny
        lda #'"'
        sta BUF,y
        iny
        ldx #0
:       lda fname,x
        sta BUF,y
        iny
        inx
        cpx flen
        bne :-
        lda #'"'
        sta BUF,y
        iny
        lda ftype
        beq @dr
        lda #','
        sta BUF,y
        iny
        lda ftype
        sta BUF,y
        iny
@dr:    lda drive               ; another drive: /Dn
        cmp mydrv
        beq @end
        lda #' '
        sta BUF,y
        iny
        lda #'/'
        sta BUF,y
        iny
        lda #'D'
        sta BUF,y
        iny
        lda drive
        ldx #'0'-1              ; (8-30: the tens, if any, then the units)
:       inx
        sec
        sbc #10
        bcs :-
        adc #10+'0'
        pha
        cpx #'0'
        beq :+
        txa
        sta BUF,y
        iny
:       pla
        sta BUF,y
        iny
@end:   lda #0
        sta BUF,y
        lda mydrv               ; txed64 from READ's drive (home's path)
        sta k_dev
        jsr hm_line
        jsr sys_back            ; the machine as BASIC knows it
        jsr sw_edit             ; READ kept in the REU meanwhile: back
        bcs :+                  ;  here, as it was
        rts
:       ldx #0                  ; "RUNNING TXED64.R64"
:       lda txt_runp,x
        beq :+
        jsr CHROUT
        inx
        bne :-
:       lda #KEY_RETURN
        jsr CHROUT
        ldx #$FA                ; a fresh stack for BASIC
        txs
; exec: the program in BUF (k_len, k_dev) run by the launcher, which
; then loads the shell in KEEP: xdos64's nucleus when READY is hooked to
; it, else the tape buffer's (ours copied there: the same bytes as every
; shell's). Not run from a shell (READY not hooked): READY not hooked
; either, so the program ends in BASIC; one that does not load brings
; the first file of READ's drive (the launcher's ":*")
exec:   lda IERROR+1
        cmp #>N_HOOK
        bne :+
        lda IERROR
        cmp #<N_HOOK
        bne :+
        jmp N_RUN
:       ldx #0                  ; the launcher to the tape buffer
:       lda __LAUNCH_LOAD__,x
        sta __LAUNCH_RUN__,x
        inx
        cpx #<__LAUNCH_SIZE__
        bne :-
        lda IERROR+1            ; hooked to it: the shell's there in KEEP
        cmp #>l_hook
        bne :+
        lda IERROR
        cmp #<l_hook
        beq @run
:       lda IERROR              ; not: no shell
        sta k_old
        lda IERROR+1
        sta k_old+1
        lda #0
        sta k_shlen
        lda mydrv
        sta k_shdev
@run:   jmp l_run

; quit: the machine as it was; back to BASIC (and the shell)
quit:   jmp sys_quit

        .pushseg
; The file API (0.81, docs/FILEAPI.md): xdos64's library when it answers
; (fc_find at the start), else rd_kern: no room for the stub (fstub.inc,
; 225 bytes), so READ's own f_read on the KERNAL, as before 0.81
FS_FNLEN = FNLEN
FS_NOCODE = 1
        .include "fstub.inc"
FC_NONE = rd_kern
; rd_kern: f_read (rfcb's length) to tp from LF_FILE by CHRIN, STATUS
; looked at before each byte (READ's loop before 0.81); the file stays
; the input between calls (one TALK, as before: doc_read's CLRCHN ends it)
rd_kern:
        lda DFLTN
        cmp drive
        beq :+
        ldx #LF_FILE
        jsr CHKIN
        bcs @x
:       ldy #0                  ; (rd_n: the place; CHRIN keeps no Y)
        sty rd_n
@l:     lda STATUS
        bne @end
        jsr CHRIN
        ldy rd_n
        sta (tp),y
        iny
        sty rd_n
        cpy rfcb+FC_LEN
        bne @l
        ldx rd_n                ; all: 256 (rd_n 0) or the length
        ldy #1
        txa
        beq :+
        dey
:       clc
        rts
@end:   ldx rd_n
        ldy #0
        lda #FE_EOF
        sec
@x:     rts
        .segment "HICODE"
        .include "fcall.inc"

        .segment "HICODE"
; sw_edit: EDIT's line in BUF run while READ waits in the REU (xdos64's
; sw_run, +W): its code and variables kept ($0800 to the rows' tables:
; the rows and the text are made again, the file read again, as txed64
; may have changed it). Carry clear: back, READ set up again as at its
; start, the screen drawn, at the same row; carry set: not done (no
; xdos64 0.18, no REU, no room), the machine as sys_back left it
sw_edit:
        lda XSIG                ; the core's stub there?
        cmp #'X'
        bne @no
        lda XSIG+1
        cmp #'U'
        bne @no
        lda mydrv               ; (A: the drive, Y: the end page)
        ldy #>R_BASE
        xcall "sw_run"
        bcs @r
        lda #RAM_IO             ; as at the start
        sta R6510
        lda #$80
        sta MODE
        lda #0
        sta NDX
        lda #FONT_MEM
        sta VIC_MEMSETUP
        lda #COL_INK
        sta VIC_BG0
        lda #0
        sta VIC_SPREN
        jsr irq_on
        lda frame
:       cmp frame
        beq :-
        jsr mouse_init
        lda top                 ; the row shown, for doc_read
        sta sw_top
        lda top+1
        sta sw_top+1
        lda #0                  ; the screen, no text yet (its rows were
        sta nr                  ;  not kept; sys_back had cleared the
        sta nr+1                ;  screen kept)
        sta maxtop
        sta maxtop+1
        sta top
        sta top+1
        jsr draw_screen
        inc sw_keep
        jsr doc_open            ; (gone: no text, the drive's answer)
        bcs :+
        jsr doc_read
:       lda #0
        sta sw_keep
        clc
@r:     rts
@no:    sec
        rts

; cs_try: CHOOSE run through xdos64's swap (common/chooseswap.inc), READ
; kept to R_BASE (the rows and the text above it CHOOSE leaves alone);
; carry clear: it ran, its answer in ch_out, ch_olen, ch_drive, ch_type,
; cs_no 1 when cancelled; carry set: not done (no xdos64 0.18, no REU, no
; room, no CHOOSE 0.23): our own chooser
cs_try: lda #0                  ; (CHOOSE has its own pointer)
        sta VIC_SPREN
        lda mydrv               ; CHOOSE from READ's drive
        sta cs_args+1
        lda drive
        ldx #<cs_args
        ldy #>cs_args
        jsr choose_swap
        bcs @r
        ldx CS_LEN
        stx ch_olen
        lda #1
        cpx #0
        beq @no
:       lda CS_NAME-1,x
        sta ch_out-1,x
        dex
        bne :-
        lda CS_DRV
        sta ch_drive
        lda CS_TYPE
        sta ch_type
        lda #0
@no:    sta cs_no
        clc
@r:     rts
HM_LINE = 1
HM_SURE = 1
HM_FIND = 1                     ; (0.86: programs in C:, ACC:, APP: too)
FD_THERE = 1
FD_XDHERE = 1
FD_LDEV = fd_dev
HM_OKCODE = 1
        .include "chooseswap.inc"
        .include "home.inc"

; sw_top_set: doc_read's top: the row kept by sw_edit (not past the end)
sw_top_set:
        lda sw_keep
        beq @r
        ldx sw_top
        lda sw_top+1
        cmp maxtop+1
        bcc @ok
        bne @max
        cpx maxtop
        bcc @ok
@max:   ldx maxtop
        lda maxtop+1
@ok:    stx top
        sta top+1
@r:     rts
        .popseg

        .pushseg                ; the tiny preferences (common/prefs.inc:
        .segment "HICODE"       ;  sys_back's colours, the pointer's): CODE
        .include "prefs.inc"    ;  is full
        .popseg
APP_QUITFX = $8000              ; the TV off on quitting: 6 pages lent (the text, dead by then)
APP_INIT_HI = 1                 ; (CODE is full)
        .include "app.inc"
LAUNCH_ONLY = 1                 ; (the launcher's resident part only)
        .include "launcher.inc"
        .segment "CODE"

; ---------------------------------------------------------------------------
; The screen

; draw_screen: the paper, the title bar, the buttons, the text, the status
; line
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
        jsr draw_title
        lda #<bar
        ldy #>bar
        jsr draw_bar
        jsr draw_text
        jmp status_back

; draw_title: the close box, READ and its version, the file's name, the
; stripes
draw_title:
        ldx #39
:       lda #CH_STRIPES
        sta SCREEN,x
        lda #COL_PAPER
        sta COLRAM,x
        dex                     ; (on the paper: the font's own title bar)
        bpl :-
        lda #CH_CLOSE
        sta SCREEN
        lda #CH_BLOCK
        sta SCREEN+1
        ldx #0
        ldy #2
        jsr at
        lda #COL_PAPER
        sta pcol
        lda #<txt_title
        ldy #>txt_title
        jsr puts
        jsr ttl_nm              ; the name, no path
:       cpx flen
        beq :+
        cpx ttl_e
        beq :+
        lda fname,x
        jsr scr_rev
        jsr putc
        inx
        bne :-
:       lda #CH_BLOCK
        jsr putc
.ifdef FEEDBACK
        jsr fb_icon             ; the @ in the title bar's corner
.endif
        rts

; draw_bar: the text at A/Y (ASCII) as buttons on row 1: {K the key K
; (the next letter in the key's colour), ~K the key K (not shown); a
; space the paper, no key; $A0 a button's space. The keys by column in
; bar_key
draw_bar:
        sta cp
        sty cp+1
        ldx #BAR_ROW
        ldy #0
        jsr at
        lda #0
        sta bi
        sta bcol
        sta key
        sta kcol
@n:     ldy bi
        lda (cp),y
        beq @rest
        inc bi
        cmp #'{'
        bne :+
        lda #COL_KEY
        sta kcol
        bne @kb
:       cmp #'~'
        bne :+
@kb:    ldy bi
        lda (cp),y              ; {K, ~K: the key K, not shown
        sta key
        inc bi
        jmp @n
:       cmp #' '
        bne :+
        ldy bcol                ; between buttons: the paper, no key
        lda #CH_BLOCK
        sta (dp),y
        lda #COL_PAPER
        sta (ep),y
        lda #0
        sta key
        jsr @k
        jmp @n
:       jsr scr_rev
        ldy bcol
        sta (dp),y
        lda kcol                ; a key's letter, or the button
        bne :+
        lda #COL_BTN
:       sta (ep),y
        lda #0
        sta kcol
        jsr @k
        jmp @n
@rest:  rts
@k:     ldx bcol                ; the key at this column
        lda key
        sta bar_key,x
        inc bcol
        rts

; draw_text: the rows from top; the scroll bar
draw_text:
        lda #0
        sta redraw
        ldx #0
:       stx dl_i
        jsr draw_row
        ldx dl_i
        inx
        cpx #L_ROWS
        bne :-
        jsr sb_draw
        jmp status_back

; draw_row: row X of the screen (the text's row top + X); with probe set
; nothing drawn: pr_hit 1 when column pr_col is in a link, pr_at its "["
draw_row:
        stx dr_r
        lda #0
        sta pr_hit
        lda probe
        bne :++
        txa
        clc
        adc #L_ROW
        tax
        ldy #0
        jsr at
        ldy #SB_COL-1           ; blank first (the bar's column too, when
        lda maxtop              ;  there is none)
        ora maxtop+1
        bne :+
        iny
:       lda #CH_BLOCK
        sta (dp),y
        lda #COL_PAPER
        sta (ep),y
        dey
        bpl :-
:       lda dr_r
        clc
        adc top
        sta rw
        lda top+1
        adc #0
        sta rw+1
; row_draw: row rw (dp the screen's row): text, a rule; dr_x its end
row_draw:
        lda rw+1                ; past the end: nothing
        cmp nr+1
        bcc :+
        bne @no
        lda rw
        cmp nr
        bcc :+
@no:    rts
:       lda rw
        sta dr_rw
        lda rw+1
        sta dr_rw+1
        jsr row_get             ; rpt, rfl: the next row's start, when it
        lda rfl                 ;  goes on from this one, is where to stop
        sta dr_f
        lda rpt
        sta tp
        lda rpt+1
        sta tp+1
        lda #$FF
        sta dr_stop
        sta dr_stop+1
        inc rw
        bne :+
        inc rw+1
:       lda rw+1
        cmp nr+1
        bcc :+
        bne @kind
        lda rw
        cmp nr
        bcs @kind
:       jsr row_get
        lda rfl
        and #F_CONT
        beq @kind
        lda rpt
        sta dr_stop
        lda rpt+1
        sta dr_stop+1
@kind:  lda x0
        sta dr_x
        lda dr_f
        and #F_KIND
        bne :+
        jmp dr_text
:       cmp #K_UNDER
        beq @under
        ldx #CH_HLINE           ; a rule: as long as its line
        cmp #K_RULE
        beq :+
        ldx #CH_STRIPES
:       stx dr_g
        ldy #0
:       lda (tp),y
        cmp #$0D
        beq dr_rule
        iny
        bne :-
@under: lda dr_rw               ; a heading's rule: as long as the row
        ora dr_rw+1             ;  before it (drawn without showing)
        beq dr_none
        lda dr_f
        pha
        lda probe
        pha
        lda #1
        sta probe
        lda #$FF
        sta pr_col
        lda dr_rw
        sec
        sbc #1
        sta rw
        lda dr_rw+1
        sbc #0
        sta rw+1
        jsr row_draw
        pla
        sta probe
        ldx #CH_HLINE
        pla
        lsr a
        bcc :+
        ldx #CH_STRIPES
:       stx dr_g
        lda dr_x
        sec
        sbc x0
        tay
; dr_rule: Y glyphs dr_g from x0, at most the width
dr_rule:
        tya
        cmp wid
        bcc :+
        lda wid
:       tax
        beq dr_none
        lda probe
        bne dr_none
        ldy x0
:       lda dr_g
        sta (dp),y
        iny
        dex
        bne :-
dr_none:
        rts

; dr_text: a row of text from tp to its end (a CR, or dr_stop): Markdown's
; marks hidden, the colours by the state; what is lit in COL_HIT
dr_text:
        lda dr_f
        and #ST_BOLD|ST_CODE|ST_LINK
        sta st
        and #ST_LINK            ; in a link from the row before: its "["
        beq @b
        lda tp
        sta lp
        lda tp+1
        sta lp+1
        ldy #0
:       lda lp
        bne :+
        dec lp+1
:       dec lp
        lda (lp),y
        cmp #'['
        bne :--
        lda lp
        sta lk_at
        lda lp+1
        sta lk_at+1
@b:     lda dr_f
        bpl :+
        inc dr_x                ; a bullet's next rows: indented
        inc dr_x
:       and #F_BULLET
        beq @c
        lda probe
        bne :+
        ldy dr_x
        lda #CH_BULLETG
        sta (dp),y
:       inc dr_x
        inc dr_x
@c:     lda tp+1                ; the row's end?
        cmp dr_stop+1
        bcc :+
        bne @end
        lda tp
        cmp dr_stop
        bcc :+
@end:   rts
:       ldy #0
        lda (tp),y
        cmp #$0D
        beq @end
        lda tp
        sta dr_q
        lda tp+1
        sta dr_q+1
        jsr md_step
        bcc @vis
        lda lk_new              ; hidden; a link starts: its "["
        beq @c
        lda dr_q
        sta lk_at
        lda dr_q+1
        sta lk_at+1
        jmp @c
@vis:   jsr pet2f
        sta dr_ch
        lda probe
        beq @draw
        lda dr_x                ; (probing: the column asked for)
        cmp pr_col
        bne @nx
        lda st
        and #ST_LINK
        beq @nx
        sta pr_hit
        lda lk_at
        sta pr_at
        lda lk_at+1
        sta pr_at+1
        jmp @nx
@draw:  ldx #COL_PAPER          ; its colour
        lda st
        lsr a
        bcc :+
        ldx #COL_BOLD
:       lsr a
        lsr a
        bcc :+
        ldx #COL_LINK
:       lda st
        and #ST_CODE
        beq :+
        ldx #COL_CODE
:       lda hl_k                ; lit?
        beq @put
        lda dr_q+1
        cmp hl_a+1
        bcc @put
        bne :+
        lda dr_q
        cmp hl_a
        bcc @put
:       lda dr_q+1
        cmp hl_b+1
        bcc :+
        bne @put
        lda dr_q
        cmp hl_b
        bcs @put
:       ldx #COL_HIT
@put:   lda dr_x
        sec
        sbc x0
        cmp wid
        bcs @nx
        ldy dr_x
        lda dr_ch
        sta (dp),y
        txa
        sta (ep),y
@nx:    inc dr_x
        jmp @c
@r:     rts

; at: dp = the screen at row X, column Y; ep its colour RAM; cx 0
at:     tya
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

; puts: the text at A/Y (font codes, $00 at its end) at dp + cx, in pcol
puts:   sta cp
        sty cp+1
        ldy #0
:       lda (cp),y
        beq :+
        sty ps_y
        jsr putc
        ldy ps_y
        iny
        bne :-
:       rts

; putc: the font code A at dp + cx, in pcol; cx moves on (A, X, Y kept)
putc:   sty pc_y
        ldy cx
        sta (dp),y
        pha
        lda pcol
        sta (ep),y
        pla
        inc cx
        ldy pc_y
        rts

; scr_rev: ASCII (PETSCII, the upper case set) to its code in the font
scr_rev:
        cmp #$40
        bcc :+
        and #$3F
:       ora #$80
        rts

; pet2f: a PETSCII character of the text (the lower and upper case set)
; -> its code in chars14_mac (? for those it has not)
pet2f:  cmp #$20
        bcc @q
        cmp #$40
        bcc @o80                ; $20-$3F: space, digits, signs
        beq @at
        cmp #$5B
        bcc @o80                ; $41-$5A: a-z
        cmp #$60
        bcc @a40                ; $5B-$5F: [ \ ] ^ <-
        cmp #$80
        bcc @shift              ; $60-$7F: A-Z (as $C0-$DF)
        cmp #$A0
        beq @r                  ; SHIFT + SPACE
        cmp #PET_UNDER
        beq @und
        cmp #$C1
        bcc @q
        cmp #$DB
        bcs @q
        sec                     ; $C1-$DA: A-Z
        sbc #$40
@r:     rts
@o80:   ora #$80
        rts
@at:    lda #$80
        rts
@a40:   clc
        adc #$40
        rts
@shift: and #$1F
        beq @q
        cmp #27
        bcs @q
        ora #$80
        rts
@und:   lda #CH_BLANK
        rts
@q:     lda #CH_QUEST
        rts

; ---------------------------------------------------------------------------
; The text: Markdown's marks, the rows

; md_step: the character at tp: carry clear, A the character shown (tp
; past it); carry set, a mark (tp past it: **, `, a link's [ and ](FILE)).
; st the state (ST_BOLD, ST_CODE, ST_LINK) changed by the marks; lk_new 1
; when a link starts. Plain text (md 0): every character shown. tp must
; not be at a CR
md_step:
        ldy #0
        sty lk_new
        lda (tp),y
        ldx md
        beq @vis
        jsr is_tick             ; ` (SHIFT + *, $60 or $C0): code
        bne @nt
        lda st
        eor #ST_CODE
        sta st
        jmp @hid1
@nt:    lda st
        and #ST_CODE
        bne @vis0               ; in code: all as it is
        lda (tp),y
        cmp #'*'
        bne @nb
        iny
        lda (tp),y
        dey
        cmp #'*'
        bne @vis0
        lda st                  ; **: bold
        eor #ST_BOLD
        sta st
        jsr inc_tp
        jmp @hid1
@nb:    cmp #']'
        bne @nl
        lda st
        and #ST_LINK
        beq @vis0
        lda st                  ; a link's end: "](FILE)" hidden
        and #<~ST_LINK
        sta st
        jsr inc_tp
        lda (tp),y
        cmp #'('
        bne @hid
:       lda (tp),y
        cmp #$0D
        beq @hid
        jsr inc_tp
        cmp #')'
        bne :-
        beq @hid
@nl:    cmp #'['
        bne @vis0
        jsr is_link
        bcc @vis0
        lda st                  ; a link's start
        ora #ST_LINK
        sta st
        inc lk_new
        bne @hid1
@vis0:  ldy #0
        lda (tp),y
@vis:   jsr inc_tp
        clc
        rts
@hid1:  jsr inc_tp
@hid:   sec
        rts

; is_tick: Z set when A is a code mark: $60 (as asc2pet makes `) or $C0
; (SHIFT + *, typed on the C64)
is_tick:
        cmp #$60
        beq :+
        cmp #$C0
:       rts

; inc_tp: tp one on (A kept)
inc_tp: inc tp
        bne :+
        inc tp+1
:       rts

; is_link: carry set when tp is at a link: "[text](FILE)" on one line;
; lk_ts the target's place from tp, lk_tl its length, lk_end the place
; after ")". tp kept
is_link:
        ldy #1
:       lda (tp),y
        cmp #$0D
        beq @no
        cmp #']'
        beq :+
        iny
        cpy #100
        bcc :-
@no:    clc
        rts
:       iny
        lda (tp),y
        cmp #'('
        bne @no
        iny
        sty lk_ts
:       lda (tp),y
        cmp #$0D
        beq @no
        cmp #')'
        beq :+
        iny
        cpy #200
        bcc :-
        bcs @no
:       tya
        sec
        sbc lk_ts
        beq @no
        cmp #LINK_MAX+1
        bcs @no
        sta lk_tl
        iny
        sty lk_end
        sec
        rts

; row_get: row rw's start (rpt) and flags (rfl)
row_get:
        lda rw
        clc
        adc #<R_BASE
        sta rp
        lda rw+1
        adc #>R_BASE
        sta rp+1
        ldy #0
        lda (rp),y
        sta rpt
        lda rp+1
        clc
        adc #>MAXR
        sta rp+1
        lda (rp),y
        sta rpt+1
        lda rp+1
        clc
        adc #>MAXR
        sta rp+1
        lda (rp),y
        sta rfl
        rts

; row_addr: rpt = row rw's start; past the last row: the text's end
row_addr:
        lda rw+1
        cmp nr+1
        bcc row_get
        bne :+
        lda rw
        cmp nr
        bcc row_get
:       lda txt_e
        sta rpt
        lda txt_e+1
        sta rpt+1
        rts

; row_of: rw = the row qp is in (the last whose start is not past it)
row_of: lda #0
        sta rw
        sta rw+1
        sta ro_r
        sta ro_r+1
@n:     jsr row_addr            ; (past the end: the text's end)
        lda rw+1
        cmp nr+1
        bcc :+
        bne @end
        lda rw
        cmp nr
        bcs @end
:       lda qp+1                ; this row's start past qp: the one before
        cmp rpt+1
        bcc @end
        bne :+
        lda qp
        cmp rpt
        bcc @end
:       lda rw
        sta ro_r
        lda rw+1
        sta ro_r+1
        inc rw
        bne @n
        inc rw+1
        bne @n
@end:   lda ro_r
        sta rw
        lda ro_r+1
        sta rw+1
        rts

; row_put: a row (rpt, rfl) added; carry set: no room (the table full)
row_put:
        lda nr+1
        cmp #>MAXR
        bcc :+
        rts
:       lda nr
        clc
        adc #<R_BASE
        sta rp
        lda nr+1
        adc #>R_BASE
        sta rp+1
        ldy #0
        lda rpt
        sta (rp),y
        lda rp+1
        clc
        adc #>MAXR
        sta rp+1
        lda rpt+1
        sta (rp),y
        lda rp+1
        clc
        adc #>MAXR
        sta rp+1
        lda rfl
        sta (rp),y
        inc nr
        bne :+
        inc nr+1
:       clc
        rts

; build: the rows made from the text, at the width wid: each line's
; words wrapped; Markdown's headings, bullets and marks (md); rules.
; nr the rows, maxtop the highest top; rcut 1 when the table was full
build:  lda #0
        sta nr
        sta nr+1
        sta rcut
        lda #<TXT
        sta tp
        lda #>TXT
        sta tp+1
@line:  lda tp+1                ; the text's end?
        cmp txt_e+1
        bcc :+
        bne @done
        lda tp
        cmp txt_e
        bcc :+
@done:  jmp @end
:       lda tp
        sta rpt
        lda tp+1
        sta rpt+1
        jsr is_rule             ; a rule: its own row
        bcc @hd
        sta rfl
        jsr row_put
        bcs @full
@skip:  ldy #0                  ; to the next line
:       lda (tp),y
        jsr inc_tp
        cmp #$0D
        bne :-
        beq @line
@full:  inc rcut
        jmp @end
@hd:    lda #0
        sta hd
        sta lf
        sta st
        lda md
        beq @row
        ldy #0                  ; "# ", "## " ... a heading
        lda (tp),y
        cmp #'#'
        bne @bul
:       iny
        lda (tp),y
        cmp #'#'
        beq :-
        cmp #' '
        bne @row
        cpy #7
        bcs @row
        sty hd                  ; (1: #, 2 and more: ##)
:       iny                     ; the spaces after it
        lda (tp),y
        cmp #' '
        beq :-
        jmp @adv
@bul:   cmp #'-'                ; "- ", "* ": a bullet
        beq :+
        cmp #'*'
        bne @row
:       iny
        lda (tp),y
        cmp #' '
        bne @row
        iny
        lda #F_BULLET
        sta lf
@adv:   tya
        clc
        adc tp
        sta tp
        bcc @row
        inc tp+1
@row:   lda tp                  ; a row starts here, in this state
        sta b_rs
        lda tp+1
        sta b_rs+1
        lda st
        sta b_rst
        lda #0
        sta b_sp+1              ; (no space yet)
        sta b_col
        lda lf                  ; a bullet's rows: 2 columns less
        beq :+
        lda #2
        sta b_col
:
@ch:    ldy #0
        lda (tp),y
        cmp #$0D
        beq @eol
        lda tp
        sta b_q
        lda tp+1
        sta b_q+1
        jsr md_step
        bcs @ch
        cmp #' '                ; a space: a place to wrap
        bne :+
        lda b_q
        sta b_sp
        lda b_q+1
        sta b_sp+1
        lda st
        sta b_spst
:       lda b_col
        cmp wid
        bcc @fits
        lda b_sp+1              ; too long: after the last space, else
        beq @hard               ;  here
        lda b_sp
        clc
        adc #1
        sta tp
        lda b_sp+1
        adc #0
        sta tp+1
        lda b_spst
        sta st
        jmp @emit
@hard:  lda b_q
        sta tp
        lda b_q+1
        sta tp+1
@emit:  jsr @put
        bcs @fl
        lda lf                  ; the next rows: going on (a bullet's
        and #F_BULLET|F_INDENT  ;  indented)
        beq :+
        lda #F_INDENT
:       ora #F_CONT
        sta lf
        jmp @row
@fl:    jmp @full
@fits:  inc b_col
        jmp @ch
@eol:   jsr @put
        bcs @fl
        jsr inc_tp              ; (past the CR)
        lda hd                  ; a heading: its rule
        beq @nl
        lda tp
        sta rpt
        lda tp+1
        sta rpt+1
        ldx #K_UNDER
        lda hd
        cmp #1
        bne :+
        ldx #K_UNDER|1          ; (#: double)
:       stx rfl
        jsr row_put
        bcs @fl
@nl:    jmp @line
@put:   lda b_rs                ; the row: from b_rs, in b_rst, lf
        sta rpt
        lda b_rs+1
        sta rpt+1
        lda b_rst
        ora lf
        sta rfl
        jmp row_put
@end:   lda nr                  ; the highest top
        sec
        sbc #L_ROWS
        sta maxtop
        lda nr+1
        sbc #0
        sta maxtop+1
        bcs :+
        lda #0
        sta maxtop
        sta maxtop+1
:       rts

; is_rule: carry set when the line at tp is all "-" (A = K_RULE) or all
; "=" (K_RULE2), 2 or more
is_rule:
        ldy #0
        lda (tp),y
        cmp #'-'
        beq :+
        cmp #'='
        bne @no
:       sta ir_c
:       iny
        lda (tp),y
        cmp #$0D
        beq :+
        cmp ir_c
        beq :-
@no:    clc
        rts
:       cpy #2
        bcc @no
        lda ir_c
        cmp #'-'
        beq :+
        lda #K_RULE2
        sec
        rts
:       lda #K_RULE
        sec
        rts

; ---------------------------------------------------------------------------
; The status line: where the screen is, messages

; status_back: no message: the rows shown, of how many, and where
status_back:
        lda #0
        sta msg_t
draw_summary:
        ldx #39
:       lda #CH_BLOCK
        sta SCREEN+STA_ROW*40,x
        lda #COL_BTN
        sta COLRAM+STA_ROW*40,x
        dex
        bpl :-
        lda nr
        ora nr+1
        bne :+
        rts
:       ldx #STA_ROW
        ldy #1
        jsr at
        lda #COL_BTN
        sta pcol
        lda #<txt_rows          ; "ROWS 1-22 OF 140"
        ldy #>txt_rows
        jsr puts
        lda top
        clc
        adc #1
        tax
        lda top+1
        adc #0
        jsr put_dec
        lda #fbyte('-')
        jsr putc
        jsr bottom              ; (A/X)
        jsr put_dec
        lda #<txt_of
        ldy #>txt_of
        jsr puts
        ldx nr
        lda nr+1
        jsr put_dec
        ldx #STA_ROW            ; where: TOP, END, ALL or nn%
        ldy #34
        jsr at
        lda maxtop
        ora maxtop+1
        bne :+
        lda #<txt_all
        ldy #>txt_all
        jmp puts
:       lda top
        ora top+1
        bne :+
        lda #<txt_top
        ldy #>txt_top
        jmp puts
:       lda top
        cmp maxtop
        bne @pc
        lda top+1
        cmp maxtop+1
        bne @pc
        lda tcut                ; (the end: cut, when the text was)
        ora rcut
        beq :+
        lda #COL_EDIT
        sta pcol
        lda #<txt_cutend
        ldy #>txt_cutend
        jmp puts
:       lda #<txt_end
        ldy #>txt_end
        jmp puts
@pc:    jsr bottom              ; the bottom x 100 / nr, both made smaller
        stx m16                 ;  until nr fits a byte
        sta m16+1
        lda nr
        sta dvs
        lda nr+1
:       beq :+
        lsr a
        ror dvs
        lsr m16+1
        ror m16
        cmp #0
        jmp :-
:       lda #100
        jsr mul8
        lda dvs
        jsr div24
        ldx p24
        lda #0
        jsr put_dec
        lda #fbyte('%')
        jmp putc

; bottom: A/X = the last row shown, from 1 (top + L_ROWS, at most nr)
bottom: lda top
        clc
        adc #L_ROWS
        tax
        lda top+1
        adc #0
        cmp nr+1
        bcc @r
        bne :+
        cpx nr
        bcc @r
:       ldx nr
        lda nr+1
@r:     rts

; put_dec: A/X (high/low) in decimal, no leading zeros
put_dec:
        stx pd_v
        sta pd_v+1
        ldy #0                  ; the digits, the last first
@d:     lda #0                  ; pd_v / 10
        ldx #16
:       asl pd_v
        rol pd_v+1
        rol a
        cmp #10
        bcc :+
        sbc #10
        inc pd_v
:       dex
        bne :--
        ora #fbyte('0')
        pha
        iny
        lda pd_v
        ora pd_v+1
        bne @d
:       pla
        jsr putc
        dey
        bne :-
        rts

; msg: the text at A/Y (fcode, 0 at the end) on the status line for a
; while (msg_e: as an error, in COL_EDIT)
msg:    ldx #COL_BTN
        .byte $2C               ; (skips the next ldx)
msg_e:  ldx #COL_EDIT
        stx msg_col
        sta cp
        sty cp+1
        ldy #0
:       lda (cp),y
        sta msg_txt,y
        beq :+
        iny
        cpy #38
        bcc :-
        lda #0
        sta msg_txt,y
:       lda #MSG_TIME
        sta msg_t
msg_draw:
        ldx #39
:       lda #CH_BLOCK
        sta SCREEN+STA_ROW*40,x
        lda msg_col
        sta COLRAM+STA_ROW*40,x
        dex
        bpl :-
        ldx #STA_ROW
        ldy #1
        jsr at
        lda msg_col
        sta pcol
        lda #<msg_txt
        ldy #>msg_txt
        jmp puts

; msg_tick: once a frame: a message's time; at its end the rows again
msg_tick:
        lda msg_t
        beq :+
        dec msg_t
        bne :+
        jmp draw_summary
:       rts

; msg_drv: the text at A/Y (fcode), then the drive's answer (stbuf), as
; an error
msg_drv:
        sta cp
        sty cp+1
        ldy #0
:       lda (cp),y
        beq :+
        sta msg_txt,y
        iny
        bne :-
:       ldx #0
:       cpx stlen
        bcs :+
        cpy #38
        bcs :+
        lda stbuf,x
        jsr scr_rev
        sta msg_txt,y
        inx
        iny
        bne :-
:       lda #0
        sta msg_txt,y
        lda #COL_EDIT
        sta msg_col
        lda #MSG_LONG
        sta msg_t
        jmp msg_draw

        .segment "HICODE"       ; (past the font: read.cfg)
; mul8: p24 = A x m16; div24: p24 = p24 / A (the rest in A)
mul8:   sta ml_a
        lda #0
        sta p24
        sta p24+1
        sta p24+2
        ldx #8
:       asl p24
        rol p24+1
        rol p24+2
        asl ml_a
        bcc :+
        lda p24
        clc
        adc m16
        sta p24
        lda p24+1
        adc m16+1
        sta p24+1
        bcc :+
        inc p24+2
:       dex
        bne :--
        rts
div24:  sta dvs
        lda #0
        ldx #24
:       asl p24
        rol p24+1
        rol p24+2
        rol a
        bcs @s
        cmp dvs
        bcc @n
@s:     sbc dvs
        inc p24
@n:     dex
        bne :-
        rts

; ---------------------------------------------------------------------------
; The scroll bar (column 39, rows 2-23, as CHECKLIST's: docs/GUI.md): the
; arrows scroll a row, the track a page, both repeating while held; the
; thumb is dragged. A text of more than 255 rows: the sums made smaller

; sb_geom: sb_size, sb_room, sb_pos
sb_geom:
        lda #1                  ; the size: the track x the screen's share
        ldx nr+1                ;  (at least 1)
        bne :+
        lda #<(SB_TRACK*L_ROWS)
        sta p24
        lda #>(SB_TRACK*L_ROWS)
        sta p24+1
        lda #0
        sta p24+2
        lda nr
        jsr div24
        lda p24
        bne :+
        lda #1
:       sta sb_size
        lda #SB_TRACK
        sec
        sbc sb_size
        sta sb_room
        lda top                 ; the place: room x top / max, both made
        sta m16                 ;  smaller until max fits a byte
        lda top+1
        sta m16+1
        lda maxtop
        sta dvs
        lda maxtop+1
:       beq :+
        lsr a
        ror dvs
        lsr m16+1
        ror m16
        cmp #0
        jmp :-
:       lda dvs
        bne :+
        sta sb_pos
        rts
:       lda sb_room
        jsr mul8
        lda dvs
        jsr div24
        lda p24
        cmp sb_room
        bcc :+
        lda sb_room
:       sta sb_pos
        rts

; sb_draw: the bar, when the text is longer than the screen
sb_draw:
        lda maxtop
        ora maxtop+1
        bne :+
        rts                     ; (the column blank: draw_row)
:       jsr sb_geom
        ldx #0                  ; X: the row in the text
@row:   stx li
        txa
        clc
        adc #L_ROW
        tax
        ldy #SB_COL
        jsr at
        ldx li
        lda #CH_UP
        cpx #0
        beq @put
        lda #CH_DOWN
        cpx #L_ROWS-1
        beq @put
        txa                     ; the track: the thumb where it is
        sec
        sbc #1
        sec
        sbc sb_pos
        cmp sb_size
        lda #CH_SB_TRACK
        bcs @put
        lda #CH_SB_THUMB
@put:   ldy #0
        sta (dp),y
        lda #COL_BTN
        sta (ep),y
        ldx li
        inx
        cpx #L_ROWS
        bne @row
        rts

; sb_press: the button down on the bar, Y its row in the text
sb_press:
        lda #SB_DELAY
        sta sb_r
        tya
        bne :+
        lda #1                  ; the up arrow
        bne @go
:       cpy #L_ROWS-1
        bne :+
        lda #2                  ; the down arrow
        bne @go
:       dey                     ; the track: above the thumb, below it,
        tya                     ;  on it
        sec
        sbc sb_pos
        bcs :+
        lda #3
        bne @go
:       cmp sb_size
        bcc :+
        lda #4
        bne @go
:       sta sb_grab             ; the thumb: where it was taken
        lda #5
        sta sb_m
        rts
@go:    sta sb_m
        jmp sb_step

; sb_hold: each frame while the button is held after sb_press
sb_hold:
        lda sb_m
        cmp #5
        bne :+
        jmp sb_drag
:       dec sb_r
        bne @r
        lda #SB_REP
        sta sb_r
        lda sb_m                ; the track: until the thumb is there
        cmp #3
        bcc sb_step
        jsr sb_ptr
        bcc @r
        sec
        sbc sb_pos
        ldx sb_m
        cpx #4
        beq :+
        bcs @r                  ; (3: the pointer above the thumb)
        bcc sb_step
:       bcc @r                  ; (4: below it)
        cmp sb_size
        bcs sb_step
@r:     rts

; sb_step: a step of sb_m: 1 a row up, 2 down, 3 a page up, 4 down
sb_step:
        lda sb_m
        cmp #1
        bne :+
        jmp sb_up
:       cmp #2
        bne :+
        jmp sb_dn
:       cmp #3
        bne :+
        jmp sb_pu
:       jmp sb_pd
sb_up:  jsr k_up
        jmp sb_geom
sb_dn:  jsr k_down
        jmp sb_geom
sb_pu:  jsr k_pgup
        jmp sb_geom
sb_pd:  jsr k_pgdn
        jmp sb_geom

; sb_ptr: A = the pointer's cell in the track (carry set), or carry
; clear when it is not on it
sb_ptr: lda mc_row
        sec
        sbc #L_ROW+1
        bcc @no
        cmp #SB_TRACK
        bcs @no
        sec
        rts
@no:    clc
        rts

; sb_drag: the thumb follows the pointer (as far as it goes), the text
; with it: top = the cell x maxtop / room, the nearest
sb_drag:
        lda mc_row              ; the thumb's first cell: the pointer's
        sec                     ;  row less where it was taken
        sbc #L_ROW+1
        bcs :+
        lda #0
:       sec
        sbc sb_grab
        bcs :+
        lda #0
:       cmp sb_room
        bcc :+
        lda sb_room
:       sta sb_tt
        lda sb_room
        beq @r
        lda maxtop
        sta m16
        lda maxtop+1
        sta m16+1
        lda sb_tt
        jsr mul8
        lda sb_room
        lsr a
        clc
        adc p24
        sta p24
        bcc :+
        inc p24+1
        bne :+
        inc p24+2
:       lda sb_room
        jsr div24
        ldx p24
        lda p24+1
        jsr set_top
        jmp sb_geom
@r:     rts

; ---------------------------------------------------------------------------
; Files

; hm_help: a page NAME.MD not there (A = 62): run64 in a folder of a big
; drive has the help pages in HELP there (docs/INSTALL.md, Home): carry
; clear: fname and drive are now that one
        .pushseg
        .segment "HICODE"
; ttl_nm: X = the name's place in fname, past a path; ttl_e: 22 on
ttl_nm: ldx flen
:       dex
        bmi :+
        lda fname,x
        cmp #':'
        bne :-
:       inx
        txa
        clc
        adc #22
        sta ttl_e
        rts

hm_help:
        cmp #62
        beq :+
@no:    sec
        rts
:
        lda hp_try
        bne @no
        lda HM_MARK
        cmp #HM_SET
        bne @no
        ldy flen                ; .MD, no path, and room for one
        cpy #4
        bcc @no
        lda fname-3,y
        cmp #'.'
        bne @no
        lda fname-2,y
        and #$7F
        cmp #'M'
        bne @no
        lda fname-1,y
        and #$7F
        cmp #'D'
        bne @no
        ldx #0
:       lda fname,x
        cmp #':'
        beq @no
        inx
        cpx flen
        bcc :-
        tya
        clc
        adc #2+hp_n
        adc HM_LEN
        cmp #NAME_MAX+LINK_MAX+1
        bcs @no
        sta flen
        tax                     ; the name to the right
:       lda fname-1,y
        sta fname-1,x
        dex
        dey
        bne :-
        ldy #hp_n               ; "HELP/:", the path, "//" before it
:       lda hp_dir-1,y
        sta fname-1,x
        dex
        dey
        bne :-
        ldy HM_LEN
:       lda HM_PATH-1,y
        sta fname-1,x
        dex
        dey
        bne :-
        lda #'/'
        sta fname
        sta fname+1
        lda HM_DRV
        sta drive
        inc hp_try
        clc
        rts
hp_dir: .byte "HELP/:"
hp_n = * - hp_dir
        .popseg

; doc_open: the file fname (flen) opened on drive, as ftype (S, U, P; 0
; any: SEQ, then USR, then PRG on a type mismatch); carry set: not opened,
; the drive's answer on the status line (the text shown kept)
doc_open:
        lda #<txt_reading
        ldy #>txt_reading
        jsr msg
        lda #0
        sta hp_try
doc_ag: lda #0
        sta try_n
        jsr SETNAM              ; the command channel
        jsr cmd_open
        bcs @drv
        ldx #2                  ; the first type to try: ftype's
        lda ftype
:       cmp types,x
        beq :+
        dex
        bpl :-
        ldx #0
:       stx try_t
@open:  jsr set_name
        lda #LF_FILE
        ldx drive
        ldy #LF_FILE
        jsr SETLFS
        jsr OPEN
        bcs @kerr
        jsr read_status         ; there? (62: not found)
        bcc @found
        cmp #64                 ; 64, FILE TYPE MISMATCH: the next type
        bne @bad
        inc try_n
        lda try_n
        cmp #3
        bcs @bad
        ldx try_t
        inx
        cpx #3
        bcc :+
        ldx #0
:       stx try_t
        jsr CLRCHN
        lda #LF_FILE
        jsr CLOSE
        jmp @open
@found: ldx try_t
        lda types,x
        sta ftype
        clc
        rts
@kerr:  jsr read_status
@bad:   pha
        jsr CLRCHN
        lda #LF_FILE
        jsr CLOSE
        pla
        pha
        jsr cmd_close
        pla
        jsr hm_help             ; (a help page: home's)
        bcs @drv
        jmp doc_ag
@drv:   lda #<txt_none
        ldy #>txt_none
        jsr msg_drv
        sec
        rts

; doc_read: the file opened (doc_open) read into the text, closed; the
; rows made, the top shown; a .MD file with its Markdown
doc_read:
        lda #0                  ; (its name: a .MD?)
        sta md
        sta tcut
        sta top
        sta top+1
        sta hl_k
        ldx flen
        cpx #3
        bcc @nmd
        lda fname-3,x
        cmp #'.'
        bne @nmd
        lda fname-2,x
        and #$7F
        cmp #'M'
        bne @nmd
        lda fname-1,x
        and #$7F
        cmp #'D'
        bne @nmd
        inc md
@nmd:   lda #LF_FILE            ; (0.81) through the file API: the
        sta rfcb+FC_LFN         ;  library's blocks, else the stub's
        sta rfcb+FC_SA          ;  (docs/FILEAPI.md)
        lda drive
        sta rfcb+FC_DEV
        lda #<TXT
        sta tp
        lda #>TXT
        sta tp+1
        ldx #0                  ; a PRG: its load address left out
        lda ftype               ;  (read to TXT, then overwritten)
        cmp #'P'
        bne @rd
        ldx #2
        jsr rd_blk
        bcc @rd
        jmp @close
@rd:    lda #<TXT_END           ; 256 bytes a call, as room is left
        sec
        sbc tp
        tay
        lda #>TXT_END
        sbc tp+1
        bne @blk
        tya
        beq @full               ; (the room's end: the rest not read)
        tax
        .byte $2C
@blk:   ldx #0
        jsr rd_blk
        php
        stx rd_n
        lda tp                  ; LF (from a PC) left out: the bytes
        sta qp                  ;  read moved down over them
        lda tp+1
        sta qp+1
        ldy #0
        txa
        ora rd_h
        beq @lf9
@lf:    lda (qp),y
        cmp #$0A
        beq :+
        sty st_y
        ldy #0
        sta (tp),y
        jsr inc_tp
        ldy st_y
:       iny
        cpy rd_n
        bne @lf
@lf9:   ACTIVITY                ; the border, each block (KP_ACT,
        plp                     ;  common/prefs.inc)
        bcc @rd                 ; (carry: the end, or an error)
        bcs @close
@full:  inc tcut
        ldy #0
        lda tp                  ; back to the last line's end
        sta qp
        lda tp+1
        sta qp+1
:       lda qp
        bne :+
        dec qp+1
:       dec qp
        lda qp+1
        cmp #>TXT
        bcc @close              ; (no CR at all: all kept)
        lda (qp),y
        cmp #$0D
        bne :--
        lda qp
        clc
        adc #1
        sta tp
        lda qp+1
        adc #0
        sta tp+1
@close: lda tp
        sta txt_e
        lda tp+1
        sta txt_e+1
        lda #$0D                ; a CR after it: every line ends in one
        ldy #0
        sta (tp),y
        lda #COL_FRAME          ; (the border after ACTIVITY)
        sta VIC_BORDER
        jsr CLRCHN
        lda #LF_FILE
        jsr CLOSE
        jsr cmd_close
        lda #40                 ; the rows: 40 columns when they fit on
        sta wid                 ;  one screen, else 38 and the scroll bar
        lda #0
        sta x0
        jsr build
        lda maxtop
        ora maxtop+1
        beq :+
        lda #38
        sta wid
        lda #1
        sta x0
        jsr build
:       jsr sw_top_set          ; (back from EDIT: the row it was at)
        jsr draw_title
        jsr draw_text
        lda tcut
        ora rcut
        beq :+
        lda #<txt_cut
        ldy #>txt_cut
        ldx tcut
        cpx #FE_STOP
        bne @me
        lda #<txt_stopd
        ldy #>txt_stopd
@me:    jsr msg_e
        lda #MSG_LONG
        sta msg_t
:       rts

        .pushseg
        .segment "CODE"         ; (0.86: room)
txt_stopd: fcode "STOPPED"
        .byte 0
        .popseg

; rd_blk: f_read of X bytes (0: 256) to tp, the file LF_FILE (rfcb);
; X the bytes read (rd_h: 1 when 256), carry set at the end or an error
rd_blk: stx rfcb+FC_LEN
        ldy #0
        txa
        bne :+
        iny
:       sty rfcb+FC_LEN+1
        lda tp
        sta rfcb+FC_BUF
        lda tp+1
        sta rfcb+FC_BUF+1
        lda #<rfcb
        ldx #>rfcb
        ldy #FN_READ
        jsr f_call
        bcc :+
        cmp #FE_STOP            ; (0.86: RUN/STOP, xdos64's f_read)
        bne @ke
        sta tcut
@ke:    cmp #FE_EOF             ; (the KERNAL's error: none read)
        bcs :+
        ldx #0
        ldy #0
        sec
:       sty rd_h
        rts

; set_name: SETNAM with "0:" (unless the name has a colon: a path), the
; name, "," and the type tried (types,try_t)
set_name:
        ldx #0
        ldy #0
:       cpy flen
        beq :+
        lda fname,y
        iny
        cmp #':'
        bne :-
        beq @name               ; (a colon: as it is)
:       lda #'0'
        sta cmdbuf,x
        inx
        lda #':'
        sta cmdbuf,x
        inx
@name:  ldy #0
:       cpy flen
        beq :+
        lda fname,y
        sta cmdbuf,x
        inx
        iny
        bne :-
:       lda #','
        sta cmdbuf,x
        inx
        ldy try_t
        lda types,y
        sta cmdbuf,x
        inx
        txa
        ldx #<cmdbuf
        ldy #>cmdbuf
        jmp SETNAM

; take_args: the command line (SHELL.md, Arguments): READ ["]NAME["]
; [,T] [/Dn] -> fname, flen (0: none); ,S ,U ,P the type (ftype, 0 any);
; /Dn the drive, adrive (0: none)
take_args:
        lda #0
        sta flen
        sta adrive
        sta ftype
        lda BUF                 ; run from BASIC: none
        bpl :+
        rts
:       ldy COUNT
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
        jsr @add
        iny
        bne @plain
@got:   stx flen
@sl:    lda BUF,y               ; then ,T the type, /Dn the drive
        beq @r
        iny
        cmp #','
        bne :+
        lda BUF,y
        cmp #'S'
        beq @ty
        cmp #'U'
        beq @ty
        cmp #'P'
        bne @sl
@ty:    sta ftype
        jmp @sl
:       cmp #'/'
        bne @sl
        lda BUF,y
        cmp #'D'
        bne @sl
        iny
        ldx #0                  ; X: the number
@dig:   lda BUF,y
        sec
        sbc #'0'
        cmp #10
        bcs @dn
        sta ta_d
        txa                     ; X x 10 + the digit
        asl a
        sta ta_t
        asl a
        asl a
        clc
        adc ta_t
        adc ta_d
        tax
        iny
        bne @dig
@dn:    cpx #8                  ; 8-30
        bcc @r
        cpx #31
        bcs @r
        stx adrive
@r:     rts
@add:   cpx #NAME_MAX+LINK_MAX
        bcs :+
        sta fname,x
        inx
:       rts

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

        .pushseg
        .segment "CODE"         ; (0.86: room)
cmd_close:
        jsr CLRCHN
        lda #LF_CMD
        jmp CLOSE
        .popseg

; read_status: the drive's status line into stbuf; A = its number,
; carry set when it is an error (20 or more; 99: no drive)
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
        asl a
        bcs nodev               ; (bit 7: no drive)
        bpl @rd                 ; (bit 6: the end of the line)
@end:   sty stlen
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
        rts
nodev:  jsr cmd_close
        ldx #txt_nodrive_len-1
:       lda txt_nodrive,x
        sta stbuf,x
        dex
        bpl :-
        lda #txt_nodrive_len
        sta stlen
        lda #99
        sec
        rts

; ---------------------------------------------------------------------------
; The IRQ: once a frame, at IRQ_LINE: the clock, the keys

irq_on: sei
        lda #$7F                ; CIA 1's timer IRQ off: the raster drives
        sta CIA1_ICR            ;  the keyboard scan and the clock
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

; irq_off: the KERNAL's IRQ from CIA 1's timer again
irq_off:
        sei
        lda #0
        sta VIC_IMR
        lda #$0F
        sta VIC_IRR
        lda qu_cinv
        sta CINV
        lda qu_cinv+1
        sta CINV+1
        lda #$81
        sta CIA1_ICR
        cli
        rts

irq:    lda #1
        sta VIC_IRR             ; acknowledged
        inc frame
        jsr mouse_frame         ; the mouse, the pointer (ports.inc)
        jsr UDTIM               ; the clock (and the STOP flag)
        lda #$FF                ; anything pressed in port 1 (the mouse's
        sta CIA1_PRA            ;  buttons, a joystick)? It would read as
        lda CIA1_PRB            ;  keys: no keyboard scan this frame
        cmp #$FF
        bne :+
        jsr SCNKEY
:       lda #$7F                ; port 1 for the POT registers
        sta CIA1_PRA
        lda CIA1_ICR
        pla                     ; as the KERNAL's IRQ ends
        tay
        pla
        tax
        pla
        rti

; ---------------------------------------------------------------------------
; Texts (fcode: the font's codes; 0 at the end)

        .segment "RODATA"
keys:   .byte KEY_DOWN, KEY_UP, ' ', KEY_F7, KEY_F1, 'B'
        .byte KEY_HOME, KEY_CLR, '/', KEY_CBM_F, 'N'
        .byte 'O', KEY_F3, KEY_CBM_O, 'E'
        .byte 'Q', KEY_STOP, KEY_CBM_Q, KEY_CLOSE
        .byte KEY_RIGHT, KEY_LEFT, KEY_RETURN, KEY_LARR
NKEYS = * - keys

txt_title:   fcode "READ  V", READ_VERSION, "  "
             .byte 0
ch_t_title:  .byte "READ  V", READ_VERSION, " OPEN A TEXT", 0
; the buttons: OPEN EDIT QUIT (padded, $A0 a button's space), then the
; small ones: / FIND, <- BACK (docs/GUI.md, Small buttons)
bar:         .byte "~O", $A0, "{OOPEN", $A0, " ~E", $A0, "{EEDIT", $A0
             .byte " ~Q", $A0, "{QQUIT", $A0, " {// {", KEY_LARR, KEY_LARR, 0
txt_txed:    .byte "//:TXED64.R64", 0
cs_args:     .byte >R_BASE, 8, 1 ; (choose_swap: the end page, CHOOSE's
                                ;  drive, /S as READ's own CH_STAY)
             .byte "READ  V", READ_VERSION, " OPEN A TEXT", 0
             .byte 0             ; (no mask: SEQ, USR and PRG texts)
txt_runp:    .byte "TO TXED64", 0      ; (PETSCII, on BASIC's screen)
types:       .byte "SUP"                    ; the types tried
txt_reading: fcode "READING"
             .byte 0
txt_none:    fcode "NOT OPENED: "
             .byte 0
txt_cut:     fcode "TOO LONG: ONLY ITS FIRST PART"
             .byte 0
txt_cutend:  fcode "CUT"
             .byte 0
txt_long:    fcode "NAME TOO LONG"
             .byte 0
txt_rows:    fcode "ROWS "
             .byte 0
txt_of:      fcode " OF "
             .byte 0
txt_all:     fcode "ALL"
             .byte 0
txt_top:     fcode "TOP"
             .byte 0
txt_end:     fcode "END"
             .byte 0
txt_nofind:  fcode "/ FINDS A WORD"
             .byte 0
txt_notfound: fcode "NOT FOUND"
             .byte 0
txt_wrapd:   fcode "FOUND FROM THE TOP"
             .byte 0
txt_nolink:  fcode "NO LINK THERE"
             .byte 0
txt_nomore:  fcode "NO MORE LINKS"
             .byte 0
txt_nomd:    fcode "LINKS ARE IN .MD TEXTS"
             .byte 0
txt_noback:  fcode "NOTHING TO GO BACK TO"
             .byte 0
txt_nodrive: .byte "NO DRIVE"
txt_nodrive_len = * - txt_nodrive

row_lo: .repeat 25, i
        .byte <(SCREEN + i*40)
        .endrep
row_hi: .repeat 25, i
        .byte >(SCREEN + i*40)
        .endrep

        .segment "CODE"
PORTS_JOY = 1                   ; joy_keys: fire is RETURN
PORTS_WHEEL = 1                 ; the wheel
        .pushseg                ; k_wheel: A = the rows (signed, from
        .segment "HICODE"       ;  wheel_poll), the top moved by them
k_wheel:
        tay
        clc
        adc top
        tax
        tya
        bmi :+
        lda top+1
        adc #0
        jmp set_top
:       lda top+1
        adc #$FF
        bcc :+
        jmp set_top
:       jmp k_home              ; (above the first row)
        .popseg
PORTS_WHEEL_HI = 1              ;  (its code in HICODE)
PORTS_IRQ = 1                   ; the pointer moved by the IRQ (mouse_frame)
PORTS_IRQ_HI = 2                ;  (its code in HICODE: CODE is full)
PORTS_BUSY = 1                  ; the busy cloud while the chooser reads
        .include "ports.inc"
; the file chooser (common/chooser.inc), in our skin (chars14_mac,
; GLYPHS_FONT 0: no font switch), past the font
        .segment "HICODE"
LE_BUF = sbuf                   ; (one field: the search)
        .include "lineed.inc"
        .pushseg                ; (ch_cinv off $40FF: the 6502's JMP ($xxFF))
        .segment "BSS"
        .res 1
        .popseg
CH_KEEP = 1                     ; (0.85) opened again where it was
CH_STAY = 1                     ; the drive left in the file's directory:
        .include "chooser.inc"  ;  its links are found beside it
; the feedback line (common/feedback.inc)
.ifdef FEEDBACK
.define FB_ID "READ V", READ_VERSION
        .include "feedback.inc"
.endif

; ---------------------------------------------------------------------------
; The font: chars14_mac at $2000 (read.cfg), where the VIC-II sees RAM
        .segment "FONT"
font:   .incbin "chars14_mac.bin", 0, CH_LARR*8
        .byte $FF, $EF, $CF, $80, $80, $CF, $EF, $FF   ; the back arrow:
        .incbin "chars14_mac.bin", CH_LARR*8+8, CH_BULLETG*8-CH_LARR*8-8   ; the ROM's, reversed
        .byte $FF, $FF, $E7, $C3, $C3, $E7, $FF, $FF   ; a bullet
        .incbin "chars14_mac.bin", CH_LARR*8, 8        ; the "_"
        .incbin "chars14_mac.bin", CH_BLANK*8+8, $7C0-CH_BLANK*8-8
        .assert CH_BLANK = CH_BULLETG+1, error, "the font's pieces in order"
        .assert font = $2000, error, "the font must be at $2000"
FONT_MEM = <($10 | ((font >> 10) & $0E))   ; $D018: the screen, the font

        .segment "BSS"
fd_buf:  .res 89                ; (progfind.inc) the command line as it was,
fd_exp:  .res 36
fd_len:  .res 1                 ;  its name's length,
fd_nm:   .res 1                 ;  where the bare name starts,
fd_i:    .res 1                 ;  the place looked in
fd_dev:  .res 1
fd_sht:  .res 1
drive:     .res 1               ; the text's drive
mydrv:     .res 1               ; the drive READ came from
hp_try:    .res 1               ; 1: home's HELP looked at (doc_open)
ttl_e:     .res 1               ; (the title bar: the name's end)
adrive:    .res 1               ; the drive from /Dn (0: none)
ftype:     .res 1               ; the file's type: S, U, P (0: any)
ta_d:      .res 1               ; (take_args)
ta_t:      .res 1
frame:     .res 1               ; frames (the IRQ counts)
fname:     .res NAME_MAX+LINK_MAX   ; the text's name (a path, from a link)
flen:      .res 1
cmdbuf:    .res NAME_MAX+LINK_MAX+6
try_t:     .res 1               ; (doc_open: the type tried, how many)
try_n:     .res 1
rfcb:      .res 12              ; (0.81) the text's FCB (fstub.inc)
rd_n:      .res 1               ; (doc_read: a block's bytes)
rd_h:      .res 1
stbuf:     .res 40
stlen:     .res 1
st_y:      .res 1
; the text
md:        .res 1               ; 1: Markdown (a .MD file)
wid:       .res 1               ; the rows' width: 40 or 38
x0:        .res 1               ;  their first column: 0 or 1
txt_e:     .res 2               ; the text's end (a CR there)
tcut:      .res 1               ; 1: the text cut (longer than the room)
rcut:      .res 1               ; 1: the rows' table full
nr:        .res 2               ; the rows
top:       .res 2               ; the first row shown
maxtop:    .res 2               ;  the highest
sw_top:    .res 2               ; (sw_edit: the row to come back to,
sw_keep:   .res 1               ;  and 1 when doc_read is to take it)
redraw:    .res 1               ; 1: the scroll bar moved the text
rw:        .res 2               ; (row_get: a row; its start, its flags)
rpt:       .res 2
rfl:       .res 1
ro_r:      .res 2               ; (row_of)
st:        .res 1               ; the Markdown state (md_step)
lk_new:    .res 1               ;  1: a link started
lk_ts:     .res 1               ; (is_link: the target, its length, the end)
lk_tl:     .res 1
lk_end:    .res 1
lk_at:     .res 2               ; (dr_text: the link's "[")
hl_k:      .res 1               ; what is lit: HL_...
hl_a:      .res 2               ;  from
hl_b:      .res 2               ;  to (not with)
sbuf:      .res SRCH_MAX+1      ; the text to find
slen:      .res 1
sr_c:      .res 1               ; (search)
sr_e:      .res 2               ; (k_return: the screen's end)
wrapd:     .res 1               ; (k_next: from the top again)
; going back
bs_n:      .res 1               ; files on the stack
bs_i:      .res 1
bs_name:   .res BS_N*(NAME_MAX+LINK_MAX)
bs_len:    .res BS_N
bs_type:   .res BS_N
bs_drv:    .res BS_N
bs_tlo:    .res BS_N            ; the top it was at
bs_thi:    .res BS_N
kp_name:   .res NAME_MAX+LINK_MAX   ; (cur_keep: the file shown)
kp_len:    .res 1
ch_type:   .res 1               ; (choose: the file's type)
cs_no:     .res 1               ; (cs_try: 1 cancelled)
kp_type:   .res 1
kp_drv:    .res 1
kp_top:    .res 2
; build
hd:        .res 1               ; a heading: 1 #, 2 ##
lf:        .res 1               ; the line's flags (bullet, going on)
b_rs:      .res 2               ; the row's start, its state
b_rst:     .res 1
b_q:       .res 2               ; the character being looked at
b_sp:      .res 2               ; the last space (high byte 0: none)
b_spst:    .res 1
b_col:     .res 1
ir_c:      .res 1
; the screen
cx:        .res 1               ; (putc: the column from dp)
pcol:      .res 1               ;  the colour
pc_y:      .res 1
ps_y:      .res 1
pd_v:      .res 2               ; (put_dec)
dl_i:      .res 1               ; (draw_text, draw_row)
dr_r:      .res 1
dr_f:      .res 1
dr_x:      .res 1
dr_n:      .res 1
dr_g:      .res 1
dr_ch:     .res 1
dr_q:      .res 2
dr_rw:     .res 2
dr_stop:   .res 2
probe:     .res 1               ; 1: draw_row draws nothing, finds pr_col
pr_col:    .res 1
pr_hit:    .res 1
pr_at:     .res 2
li:        .res 1
bi:        .res 1               ; (draw_bar)
bcol:      .res 1
key:       .res 1
kcol:      .res 1
bar_key:   .res 40              ; the buttons' keys by column
mb_prev:   .res 1               ; the mouse's buttons last frame
mc_btn:    .res 1               ;  the one pressed
msg_col:   .res 1               ; the message
msg_t:     .res 1               ;  its frames left (0: the rows)
msg_txt:   .res 40
sb_size:   .res 1               ; the scroll bar
sb_room:   .res 1
sb_pos:    .res 1
sb_m:      .res 1               ;  held: 1-4 a step, 5 the thumb dragged
sb_r:      .res 1
sb_grab:   .res 1
sb_tt:     .res 1
p24:       .res 3               ; (mul8, div24)
m16:       .res 2
ml_a:      .res 1
dvs:       .res 1
pc_t:      .res 1               ; (ports.inc)
pc_w:      .res 1
        .segment "CODE"
        .assert __BSS_RUN__ + __BSS_SIZE__ <= R_BASE, lderror, "the variables run into the rows"
        .assert __BSS_RUN__ + (>__BSS_SIZE__+1)*256 <= R_BASE + MAXR, lderror, "the variables (cleared by the page) run past the rows' first table"
                                ; (cleared at the start: made after reading)
