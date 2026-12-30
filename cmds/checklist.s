; ===========================================================================
; checklist - a checklist (docs/CHECKLIST.md)
;
;   CHECKLIST ["]NAME["] [,U|,S] [/Dn]  the list NAME (a .CHK file, PETSCII
;                         text) on drive n (Minibench gives it for a file
;                         on another drive than its own)
;   CHECKLIST             HOME.CHK from the drive it was loaded from, else
;                         RELEASE.CHK
;
; The list as text, scrolled, in the chars14_mac skin: items "[ ] ...",
; their continuation lines indented 4 spaces, headings underlined with
; '-' or '='. An item's box cycles [ ] -> [x] works -> [<-] needs more
; work (works partly; the back arrow, PETSCII $5F: it comes back to us)
; -> [!] broken -> [?] not sure -> [*] I don't understand the question ->
; [-] doesn't matter -> [ ] (<- or / sets [<-] at once, ? [*], - [-]; an
; old [/] (0.18) is read as [<-]; SPACE on the cursor's item, a click on its box or
; line); the right button (SHIFT + RETURN on the cursor's item) pops the
; states up (common/popup.inc). A run of 4 or more underscores is a blank
; to fill: RETURN or a click on it types the answer in place, kept as
; _ANSWER_ (an empty answer puts the blank back). N (or NOTE in the
; pop-up) adds or edits the item's note, a line "    > ..." under it.
; CRSR up/down move between items, HOME the first, F1/F7 a page. S or
; C= + S save (the file scratched and written again); Q, RUN/STOP, C= + Q
; or the close box quit (saved first when changed: a save that fails
; stays, the second Q quits without); E SEND:
; saved first if changed, then written into the Ultimate's file system
; (common/usave.inc: /SD/RUN64/RESULTS/NAME-REL-nnn.CHK), for
; tools/u64get.py to fetch by FTP; F3 or C= + O
; open another list (the file chooser). The status line counts the
; states. On opening, the cursor is on the first item still open, or with
; a blank still empty; each save or SEND writes the "#BUILD" line.
;
; A shell (docs/SHELL.md, docs/RUNNING.md): an entry's line "    ^NAME
; ARGS" names a program (shown with a run sign); R, RUN in the pop-up or a
; click on that line saves the list when changed and runs it through the
; launcher (common/launcher.inc), CHECKLIST to return to: it comes back
; on the same entry (k_state: the cursor and the first row; the list's
; name, drive and type at BUF+BK_AT, checked by a sum), from the REU
; when xdos64 has one (rx_keep), else from disk (SHELL_FILE).
;
; The text is kept as lines (up to MAXL, each up to LINE_MAX characters,
; in slots of SLOT bytes from POOL), the file's bytes as they are.
; ===========================================================================

        .include "sys.inc"
        .import __BSS_RUN__, __BSS_SIZE__
        .include "proginfo.inc"
THEME_MODES = 3                 ; light and dark (theme.inc)
        .include "theme.inc"
GLYPHS_FONT = 0                 ; chars14_mac (docs/FONT.md), the gui64 look
        .include "font.inc"     ; (fcode; glyphs.inc)
ULT_XDOS = 0                    ; the Ultimate's library built in (SEND);
        .include "ultapi.inc"   ;  xdos64's stub only for the REU (rx_keep)

.define CHECKLIST_VERSION "0.35"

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

; the states' colours (paper of the box), by the theme's mode
.if THEME_IS_DARK
COL_X    = 5                    ; green: works
COL_BAD  = 2                    ; red: broken
COL_UNS  = 9                    ; brown: not sure (orange: an answer)
COL_HUH  = 4                    ; purple: I don't understand the question
COL_NVM  = 11                   ; dark grey: doesn't matter (quiet)
COL_MORE = 7                    ; yellow: needs more work
.else
COL_X    = 13                   ; light green
COL_BAD  = 10                   ; light red
COL_UNS  = 8                    ; orange
COL_HUH  = 14                   ; light blue
COL_NVM  = 12                   ; grey: doesn't matter (quiet)
COL_MORE = 7                    ; yellow: needs more work
.endif
COL_NOTE = COL_BTN              ; a note's text
COL_ANS  = COL_ON               ; an answer

KEY_RETURN = $0D
KEY_SRETURN = $8D               ; SHIFT + RETURN
KEY_DEL   = $14
KEY_STOP  = $03
KEY_DOWN  = $11
KEY_UP    = $91
KEY_HOME  = $13
KEY_F1    = $85
KEY_F3    = $86
KEY_F7    = $88
KEY_CBM_Q = $AB                 ; C= + Q, as GETIN gives it
KEY_CBM_O = $B9                 ; C= + O
KEY_CBM_S = $AE                 ; C= + S
KEY_CBM_F = $BB                 ; C= + F: find
KEY_CLOSE = $FF                 ; (the close box clicked)
KEY_LARR  = $5F                 ; the back arrow (as chooser.inc's)

PET_x     = $58                 ; x in the lower and upper case set
PET_X     = $D8                 ; X
PET_UNDER = $A4                 ; the underscore (C= + @; ASCII "_")
PET_LARR  = $5F                 ; the back arrow: [<-] needs more work
CH_LARR   = $9F                 ; its code (pet2f: $5F + $40), the ROM's
                                ;  arrow drawn there in the FONT segment
CH_BLANK  = $E5                 ; chars14_mac's "_" (its $9F), moved to a
                                ;  spare code: a blank's underscore

BAR_ROW  = 1                    ; the buttons, the file's name
L_ROW    = 2                    ; the list: rows 2-23
L_ROWS   = 22
TX_COL   = 1                    ; the text: columns 1-38
TX_W     = 38
SB_COL   = 39                   ; the scroll bar
SB_TRACK = L_ROWS-2
SB_DELAY = 20                   ; frames before a held arrow repeats
SB_REP   = 3                    ;  then a step every 3 frames
STA_ROW  = 24
NAME_COL = 24                   ; the file's name: columns 24-38

MAXL     = 250                  ; lines at most
MAXR     = 230                  ; a list too long: the lines kept (room for
                                ;  notes and items of your own)
LINE_MAX = 40                   ; characters in a line read
ED_MAX   = 38                   ;  in a line typed
SLOT     = 40                   ; a line's room
POOL     = $6F00                ; the lines' slots, up to POOL_END (MAXL x SLOT fit;
                                ;  $6A00 before the clipboard, 0.81,
                                ;  $6500 before the line editor, 2026-12-12,
                                ;  $6600 before the pointer in the IRQ and find, 0.23)
POOL_END = $9F00
MSG_TIME = 150                  ; frames a message stays
MSG_LONG = 250                  ;  an error

K_TEXT   = 0                    ; the kinds of lines (kind)
K_ITEM   = 1
K_CONT   = 2
K_NOTE   = 3
K_RUN    = 4                    ; "    ^NAME ARGS": a program to run
                                ; (K_CONT and up: indented, in an entry)

SHELL_ID = 'C'                  ; the launcher (docs/SHELL.md)
.define SHELL_FILE "CHECKLIST.R*"  ; (12: the most KEEP holds; the launcher puts "//:" before)
BK_AT    = $40                  ; at BUF+BK_AT while a program runs: "CK",
BK_LEN   = 2+3+NAME_MAX+1       ;  drive, type, length, the name, a sum
CH_RUNS  = $E4                  ; the run sign (a spare code of the font,
                                ;  drawn in the FONT segment)
NOTE_LEN = 6                    ; "    > "

LF_FILE  = 2                    ; logical file and secondary address
LF_CMD   = 15
NAME_MAX = 16

        .segment "ZEROPAGE"     ; $22-$29: the main loop's; lent to the
ch_p:   .res 2                  ;  chooser while it runs
ch_q:   .res 2
ch_t:   .res 2
ch_c:   .res 2
cp = ch_p                       ; a text
dp = ch_q                       ; the screen
ep = ch_t                       ;  and its colour RAM
lp = ch_c                       ; a line

        .segment "ZPX": zeropage ; $57-$5E
pz:     .res 6                  ; popup.inc's (PU_ZP)
PU_ZP = pz

        .segment "LOADADDR"
        .word $0801

        .include "checklist.r64.inc"      ; (its resource lines: an app, CHECKLIST.R64)
        .segment "EXEHDR"               ; 10 SYS ..., then the letters
        prog_info "+PNCEIDAGKJH #TEI"

        .segment "CODE"

start:  lda #<__BSS_RUN__       ; the variables 0 (the BSS holds what the
        sta cp                  ;  last program left)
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
        lda adrive              ; /Dn given: the list's drive
        beq :+
        sta drive
:       jsr rx_keep             ; a copy in the REU, as loaded (xdos64)
        jsr sh_start            ; the launcher; back from a program?
        cmp #1
        bne :+
        jsr back_in
:       lda #$80                ; SHIFT + C= does not switch the font
        sta MODE
        lda #0
        sta NDX
        lda #FONT_MEM           ; the screen at $0400, the font (chars14_mac)
        sta VIC_MEMSETUP
        lda #COL_INK            ; the ink (the font: a set bit is paper)
        sta VIC_BG0
        lda #0
        sta VIC_SPREN
        lda #$FF
        sta cur
        jsr irq_on
        lda frame               ; a frame later: the POT values settled
:       cmp frame
        beq :-
        jsr mouse_init
        lda flen                ; a name given, else HOME.CHK (not there:
        bne :+                  ;  RELEASE.CHK, load_list)
        ldy #txt_home_len
        ldx #txt_home-txt_deflt
        jsr set_deflt
        inc deflt
:       jsr draw_screen
        jsr read_build          ; the disk CHECKLIST came from: its name
        jsr load_list
        lda back
        beq loop
        jsr back_at             ; back from a program: where it was

; the main loop, once a frame: the mouse, the keys, the screen
loop:   jsr ed_left         ; (a key or a click that left a field)
        jsr tick
        bcc :+
        jsr click
        jmp loop
:       jsr wh_scroll           ; the wheel (tick's wheel_poll)
        lda redraw              ; (the scroll bar moved the list)
        beq :+
        jsr draw_list
:       jsr msg_tick
        jsr GETIN
.ifdef FEEDBACK
        jsr fb_key              ; C= + B, a click on the @: feedback
.endif
        beq loop
        jsr do_key
        jmp loop

; set_deflt: the list's name = the Y letters at txt_deflt + X
set_deflt:
        sty flen
        ldy #0
:       lda txt_deflt,x
        sta fname,y
        inx
        iny
        cpy flen
        bne :-
        rts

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

; (keys: in RODATA, past the font)
key_acts:
        .word k_down-1, k_up-1, k_home-1, k_pgup-1, k_pgdn-1
        .word k_cycle-1, k_return-1, k_menu-1, k_note-1
        .word k_save-1, k_save-1, k_quit-1, k_quit-1, k_quit-1, k_quit-1
        .word k_open-1, k_open-1, k_send-1, k_run-1, k_huh-1, k_nvm-1, k_add-1, k_del-1
        .word k_more-1, k_more-1, k_find-1

; ---------------------------------------------------------------------------
; Moving: the cursor is on an entry's head (head: an item, or a line with
; a blank)

k_down: ldx cur
        inx                     ; (none: $FF + 1, the first)
        txa
        jsr head_from
        bcs set_cur
        rts
k_up:   lda cur
        cmp #$FF
        beq :+
        cmp #0
        beq :+
        sec
        sbc #1
        jsr head_back
        bcs set_cur
:       rts
k_home: lda #0
        jsr head_from
        bcs set_cur
        rts
k_pgdn: lda cur
        cmp #$FF
        bne :+
        lda #0
:       clc
        adc #L_ROWS-1
        bcs :+
        cmp n
        bcc :++
:       ldx n                   ; past the end: the last
        dex
        txa
        jsr head_back
        bcs set_cur
        rts
:       jsr head_from
        bcs set_cur
        ldx n
        dex
        txa
        jsr head_back
        bcs set_cur
        rts
k_pgup: lda cur
        cmp #$FF
        beq k_home
        sec
        sbc #L_ROWS-1
        bcs :+
        lda #0
:       jsr head_back
        bcs set_cur
        jmp k_home
set_cur:
        sta cur
        inc follow
        jmp draw_list

; head_from: the first head at line A or after: carry set, A; else clear
head_from:
        tax
:       cpx n
        bcs @no
        jsr is_head
        bcs @y
        inx
        bne :-
@no:    clc
        rts
@y:     txa
        rts

; head_back: the last head at line A (< n) or before
head_back:
        tax
:       jsr is_head
        bcs @y
        dex
        cpx #$FF
        bne :-
        clc
        rts
@y:     txa
        rts

; ---------------------------------------------------------------------------
; The states

; k_cycle: SPACE: the cursor's item to its next state
k_cycle:
        ldx cur
        cpx #$FF
        beq @r
        jsr kind
        cmp #K_ITEM
        bne @draw               ; (a question that is not an item)
        ldy #1
        lda (lp),y
        jsr st_num
        clc
        adc #1
        cmp #NSTATES
        bcc :+
        lda #0
:       jmp set_st
@draw:  jmp draw_list
@r:     rts

; k_huh: ?: the cursor's item to [*], "I don't understand the question"
; (k_nvm: -: to [-], "doesn't matter"; k_more: <- or /: to [<-], "needs
; more work")
k_huh:  lda #5
        .byte $2C
k_nvm:  lda #6
        .byte $2C
k_more: lda #2

; set_state: the cursor's item to state A (0 open, 1 works, 2 needs more
; work, 3 broken, 4 not sure, 5 not understood, 6 doesn't matter)
set_state:
        pha
        ldx cur
        jsr kind
        cmp #K_ITEM
        beq :+
        pla
        rts
:       pla
set_st: tax
        lda st_chr,x
        ldy #1
        sta (lp),y
; changed: the list changed: so marked, drawn
changed:
        lda #0
        sta sv_fail             ; (a failed save: tried again)
        lda #1
        sta dirty
        jsr draw_name
        jsr draw_list
        jmp status_back

; st_num: A, a box's character: its state 0-6, carry set; carry clear
; when it is none (Y used)
st_num: cmp #PET_X
        bne :+
        lda #PET_x
:       ldy #NSTATES-1
:       cmp st_chr,y
        beq @y
        dey
        bpl :-
        clc
        rts
@y:     tya
        sec
        rts

; ---------------------------------------------------------------------------
; The pop-up menu (common/popup.inc): the states, a note, the answer

; k_menu: SHIFT + RETURN: under the cursor's item, its first entry lit
k_menu: ldx cur
        cpx #$FF
        bne :+
        rts
:       lda #0
        sta pu_btn
        txa                     ; its row on the screen, the next
        sec
        sbc l_top
        clc
        adc #L_ROW+1
        sta pu_r
        lda #TX_COL+3
        sta pu_c
        ldy #0
        jsr menu_which
        jsr popup
        jmp menu_do

; menu_ptr: the right button: at the pointer (Y $FF: none lit)
menu_ptr:
        lda #MB_RIGHT
        sta pu_btn
        ldy #$FF
        jsr menu_which
        jsr popup_ptr
menu_do:
        bcs @r                  ; nothing chosen
        cmp #NSTATES
        bcs @n4
        jmp set_state
@n4:    beq :+                  ; NSTATES: NOTE
        cmp #NSTATES+1
        bne @n5
        jmp k_add               ; NEW ITEM
@n5:    cmp #NSTATES+2
        bne @ans
        jmp k_send              ; SEND
@ans:   cmp #NSTATES+4          ; then ANSWER (when there), else RUN
        beq @run
        ldx mn_a
        beq @run
        jmp k_return            ; ANSWER
@run:   jmp k_run
:       jmp k_note              ; NOTE
@r:     rts

; menu_which: A/X the menu for the cursor's entry: with ANSWER when it
; has a blank (Y kept)
menu_which:
        sty mw_y
        ldx cur
        jsr blank_of            ; mn_a: 1 with ANSWER, then 2 with RUN
        lda #0
        rol a
        sta mn_a
        jsr run_of
        lda #0
        rol a
        asl a
        ora mn_a
        tax
        lda mn_lo,x
        pha
        lda mn_hi,x
        tax
        pla
        ldy mw_y
        rts

; pu_tick: a frame while the menu is open (popup.inc)
pu_tick:
        jmp tick

; ---------------------------------------------------------------------------
; Answers and notes: a line typed

; k_return: RETURN: the answer to the cursor's entry's blank; none: its
; note
k_return:
        ldx cur
        cpx #$FF
        bne :+
        rts
:       jsr blank_of
        bcs :+
        jmp k_note
:       tax
; edit_blank: the blank (or the answer) on line X typed
edit_blank:
        stx ed_line
        jsr find_blank
        jsr line_to_ed
        lda bl_k
        bne @ans
        ldy bl_s                ; the underscores -> "__", the answer
        lda #PET_UNDER          ;  typed between them
        sta ed_txt,y
        iny
        sta ed_txt,y
        iny
        ldx bl_e                ;  the rest after them
:       cpx ed_len
        bcs :+
        lda ed_txt,x
        sta ed_txt,y
        inx
        iny
        bne :-
:       sty ed_len
        ldx bl_s
        inx
        stx ed_a
        stx ed_e
        jmp @go
@ans:   ldx bl_s                ; "_ANSWER_": the answer
        inx
        stx ed_a
        lda bl_e
        sta ed_e
@go:    lda #<txt_ans
        ldy #>txt_ans
        jsr prompt
        jsr edit
        bcs @done               ; cancelled: as it was
        lda ed_e
        cmp ed_a
        bne @store
        ldx ed_len              ; empty: the blank back ("__" ->
@sh:    dex                     ;  "____")
        cpx ed_a
        beq @fill
        lda ed_txt,x
        sta ed_txt+2,x
        jmp @sh
@fill:  lda #PET_UNDER
        ldx ed_a
        sta ed_txt-1,x
        sta ed_txt,x
        sta ed_txt+1,x
        sta ed_txt+2,x
        inc ed_len
        inc ed_len
@store: jsr store_ed
        jmp changed
@done:  jsr draw_list
        jmp status_back

; k_note: N: the cursor's entry's note, a line "    > ..." after it
k_note: ldx cur
        cpx #$FF
        bne :+
        rts
:       stx ed_cur
        lda #0
        sta ed_new
        jsr note_of
        bcs @have
        jsr entry_end           ; a new line after the entry
        jsr insert_line
        bcc :+
        lda #<txt_noroom
        ldy #>txt_noroom
        jmp msg_e
:       inc ed_new
        lda ins_at
@have:  tax
        lda #<txt_note
        ldy #>txt_note
; note_ed: line X typed from NOTE_LEN on (a note, a new item), the
; prompt A/Y; ed_new 1: the line is new (gone again when left empty)
note_ed:
        sta ed_pl
        sty ed_ph
        stx ed_line
        jsr line_to_ed
        lda ed_len              ; at least "    > "
        cmp #NOTE_LEN
        bcs :+
        lda #'>'
        sta ed_txt+4
        lda #' '
        sta ed_txt+5
        lda #NOTE_LEN
        sta ed_len
:       lda #NOTE_LEN
        sta ed_a
        lda ed_len
        sta ed_e
        lda ed_pl
        ldy ed_ph
        jsr prompt
        jsr note_edit           ; (a note wraps onto lines of its own)
        bcs @cancel
        lda ed_len
        cmp #NOTE_LEN+1
        bcc @empty
        jsr store_ed
        jmp changed
@empty: ldx ed_line             ; nothing in it: the line gone
        jsr delete_line
        jsr ed_gone
        jsr ed_back
        lda ed_new
        bne @drawn
        jmp changed
@cancel:
        lda ed_new              ; a new one: gone again
        beq @drawn
        ldx ed_line
        jsr delete_line
        jsr ed_back
@drawn: jsr draw_list
        jmp status_back

; ed_back: a new item left empty: the cursor where it was
ed_back:
        lda ed_cur
        sta cur
        rts

; edit: line ed_line typed in ed_txt (ed_len), from ed_a (fixed before),
; to ed_e (what is after it moves along), with common/lineed.inc (CRSR
; left/right, C= + CRSR right, HOME, DEL, typing inserts); RETURN ends
; (carry clear), RUN/STOP cancels (carry set); leaving it keeps what was
; typed (0.22, the user: "don't lose what was already typed if focus goes
; elsewhere"): a click (ed_pclk) or CRSR up/down, F1, F7 (ed_pkey) end it
; as RETURN does, then are done (ed_left, from the main loop); ed_e,
; ed_len then as typed
edit:   lda ed_e
        sta le_len
        lda #<ed_txt
        ldy #>ed_txt
        jsr le_init             ; (the cursor at ed_e)
        lda ed_a
        sta le_min
        lda ed_len
        sec
        sbc ed_e
        sta le_tail
        lda #ED_MAX
        sta le_max
        lda #1
        sta editing
        lda ed_line
        jsr show_line
        jsr draw_list
@draw:  jsr le_end              ; ed_e, ed_len as typed
        lda le_e
        sta ed_len
        lda le_len
        sta ed_e
        lda ed_line
        sec
        sbc l_top
        tax
        jsr draw_row
@w:     jsr tick
        bcs @clk
        jsr GETIN
        beq @w
        cmp #KEY_RETURN
        beq @ok
        cmp #KEY_STOP
        beq @cancel
        jsr ed_away             ; CRSR up/down, F1, F7: kept, then done
        bcs @ok
        jsr le_key              ; CRSR, HOME, DEL
        bcc @draw
        cmp #$A0                ; SHIFT + SPACE: a space
        bne :+
        lda #' '
:       jsr ed_ok
        bcc @w
        jsr ed_full             ; (a note full: on, the next line)
        bcs @ok
        jsr le_type
        jmp @draw
@clk:   inc ed_pclk             ; a click: kept, then done
@ok:    clc
        bcc :+
@cancel:
        sec
:       php
        lda #0
        sta editing
        plp
        rts

; ed_ok: carry set when A may be typed: $20-$5A, $C1-$DA (not [ ], the
; underscore and the graphics)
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

; ed_full: A a character to type (kept): carry set when it is to wrap
; (note_edit: ed_ch = A): a note's line full, the cursor at its end
ed_full:
        ldx ed_wrap
        beq @no
        pha
        jsr le_end
        lda le_e
        cmp le_max
        bcc @no1
        lda le_pos
        cmp le_len
        bne @no1
        pla
        sta ed_ch
        sec
        rts
@no1:   pla
@no:    clc
        rts

; line_to_ed: line ed_line into ed_txt, ed_len
line_to_ed:
        ldx ed_line
        jsr line
        sta ed_len
        tay
:       dey
        bmi :+
        lda (lp),y
        sta ed_txt,y
        jmp :-
:       rts

; store_ed: ed_txt (ed_len) into line ed_line
store_ed:
        ldx ed_line
        jsr line
        lda ed_len
        sta l_len,x
        tay
:       dey
        bmi :+
        lda ed_txt,y
        sta (lp),y
        jmp :-
:       rts

        .pushseg
        .segment "HICODE"
; ed_away: A a key typed in a field: carry set (ed_pkey = A) when it
; leaves the field (CRSR up/down, F1, F7), A kept
ed_away:
        ldx #3
:       cmp ed_akeys,x
        beq :+
        dex
        bpl :-
        clc
        rts
:       sta ed_pkey
        sec
        rts
ed_akeys: .byte KEY_UP, KEY_DOWN, KEY_F1, KEY_F7

; ---------------------------------------------------------------------------
; Find (0.23; the user: "ADD SEARCH FEATURE TO CHECKLIST, C= F"): C= + F
; opens a field on the status line; each change finds the text (case not
; mattering) in the entries' lines from the entry the find started on,
; going round past the end; RETURN or C= + F again the next match after
; the cursor's entry. The match is the cursor's entry (lit, scrolled into
; view). RUN/STOP closes it; CRSR up/down, F1, F7 and a click close it and
; are done, as in a field (ed_pkey, ed_pclk). The text is kept for the
; next find.
FD_MAX = 20                     ; "FIND: " 20 " " "  NOT FOUND": 39
k_find: ldx cur
        cpx #$FF
        bne :+
        ldx #0
:       stx fd_from
        lda #0
        sta fd_nf
        lda fd_len              ; the last search, the cursor at its end
        sta le_len
        lda #FD_MAX
        sta le_max
        lda #<fd_txt
        ldy #>fd_txt
        jsr le_init
@draw:  lda le_len
        sta fd_len
        jsr fd_show
@w:     jsr tick
        bcs @clk
        jsr GETIN
        beq @w
        cmp #KEY_RETURN
        beq @next
        cmp #KEY_CBM_F
        beq @next
        cmp #KEY_STOP
        beq @end
        jsr ed_away             ; CRSR up/down, F1, F7: closed, then done
        bcs @end
        jsr le_key              ; CRSR, HOME, DEL
        bcc @chg
        cmp #$A0                ; SHIFT + SPACE: a space
        bne :+
        lda #' '
:       jsr ed_ok
        bcc @w
        jsr le_type
@chg:   lda le_len
        sta fd_len
        lda fd_from             ; found again from where it started
        jsr fd_go
        jmp @draw
@next:  lda #0                  ; the next: after the cursor's entry
        ldx cur                 ;  (none: from the top)
        cpx #$FF
        beq :+
        jsr entry_end
:       jsr fd_go
        jmp @draw
@clk:   inc ed_pclk             ; a click: closed, then done
@end:   jmp status_back

; fd_go: find from line A (round past the end): found, the cursor's entry
; (fd_nf 0); else fd_nf 1. An empty text finds nothing and says nothing
fd_go:  ldx #0
        stx fd_nf
        ldx fd_len
        beq @r
        sta fm_l
        lda n
        beq @no
        sta fm_n
@l:     ldx fm_l
        cpx n
        bcc :+
        ldx #0
:       stx fm_l
        jsr fd_match
        bcc @nx
        jsr owner               ; in an entry: its head
        bcs @hit
@nx:    inc fm_l
        dec fm_n
        bne @l
@no:    inc fd_nf
@r:     rts
@hit:   stx cur
        inc follow
        jmp draw_list

; fd_match: X a line (kept): carry set when fd_txt (fd_len) is in it
fd_match:
        stx fm_x
        jsr line                ; lp, A its length
        sec
        sbc fd_len
        bcc @no
        sta fm_last             ; the last place it may start
        lda #0
        sta fm_i
@at:    ldx #0
        ldy fm_i
@c:     cpx fd_len
        beq @yes
        lda (lp),y
        jsr fd_fold
        sta fm_c
        lda fd_txt,x
        jsr fd_fold
        cmp fm_c
        bne @nx
        inx
        iny
        bne @c
@nx:    lda fm_i
        cmp fm_last
        bcs @no
        inc fm_i
        bne @at
@yes:   ldx fm_x
        sec
        rts
@no:    ldx fm_x
        clc
        rts

; fd_fold: A a PETSCII character -> its capital letter's code ($41-$5A)
; for a letter in either case (X, Y kept)
fd_fold:
        cmp #$C1
        bcc @lo
        cmp #$DB
        bcs @r
        and #$7F
@r:     rts
@lo:    cmp #$61                ; ($60-$7F: the capitals as typed)
        bcc @r
        cmp #$7B
        bcs @r
        sbc #$1F                ; (carry clear: $20 less)
        rts

; fd_show: the find field on the status line: FIND: text, the cursor a
; white cell, NOT FOUND after it when nothing was found
fd_show:
        ldx #39
:       lda #CH_BLOCK
        sta SCREEN+STA_ROW*40,x
        lda #COL_EDIT
        sta COLRAM+STA_ROW*40,x
        dex
        bpl :-
        ldx #STA_ROW
        ldy #1
        jsr at
        lda #COL_EDIT
        sta pcol
        lda #<txt_find
        ldy #>txt_find
        jsr puts
        ldx #0
:       cpx fd_len
        bcs :+
        lda fd_txt,x
        jsr pet2f
        jsr putc
        inx
        bne :-
:       lda cx                  ; the cursor
        sec
        sbc fd_len
        clc
        adc le_pos
        tay
        lda #COL_PAPER
        sta (ep),y
        lda fd_nf
        beq :+
        inc cx
        inc cx
        lda #<txt_nf
        ldy #>txt_nf
        jmp puts
:       rts

; ed_left: the key or the click that ended a field (edit), done now
ed_left:
        lda ed_pkey
        beq :+
        ldx #0
        stx ed_pkey
        jmp do_key
:       lda ed_pclk
        beq :+
        lda #0
        sta ed_pclk
        jmp click               ; (mc_row, mc_col as clicked)
:       rts

; ed_gone: line ed_line deleted (an empty note): a click waiting on a
; line of the list below it moves up with its line; on it, dropped
ed_gone:
        lda ed_pclk
        beq @r
        lda mc_row
        sec
        sbc #L_ROW
        cmp #L_ROWS
        bcs @r                  ; (not on the list)
        adc l_top               ; the line clicked
        cmp ed_line
        bcc @r                  ; above: as it is
        bne :+
        lda #0                  ; on the note itself: gone with it
        sta ed_pclk
        rts
:       dec mc_row
@r:     rts

; draw_tick: the items ticked (any state but [ ]) and all of them, in the
; title (0.22, the user: "a count of ticked items in the title"): c_st
; as count left it
draw_tick:
        lda #0
        ldx #NSTATES-1
        clc
:       adc c_st,x
        dex
        bne :-
        sta tk_n
        ldx #0
        ldy #TK_COL
        jsr at
        ldy #TK_W-1             ; the stripes back (a shorter count)
:       lda #CH_STRIPES
        sta (dp),y
        lda #COL_PAPER
        sta (ep),y
        sta pcol
        dey
        bpl :-
        lda tk_n
        jsr put_dec
        lda #fbyte('/')
        jsr putc
        lda tk_n
        clc
        adc c_st
        jsr put_dec
        lda #fbyte(' ')
        jmp putc

; note_edit: edit, for a note (the prompt txt_note): a character typed
; at the end of a full line goes on a new note line under it, with the
; word it ends (as a screen editor wraps), the line before stored; the
; notes' lines are joined again when read (tools/checkread.py). Once a
; note has wrapped, RUN/STOP ends it as RETURN does (the word moved on
; is not lost)
note_edit:
        lda ed_pl
        cmp #<txt_note
        bne :+
        lda ed_ph
        cmp #>txt_note
        bne :+
        lda #1
        .byte $2C
:       lda #0
        sta ed_wrap
        lda #0
        sta ed_cut              ; (0: not wrapped yet)
@again: lda #0
        sta ed_ch
        jsr edit
        bcc :+
        lda ed_cut              ; cancelled: kept when it wrapped
        bne @end
        sec
        rts
:       lda ed_ch
        beq @r                  ; RETURN (carry clear)
        ldy ed_len              ; the last space: the word after it moves
@sp:    dey
        cpy #NOTE_LEN
        bcc @nosp
        lda ed_txt,y
        cmp #' '
        bne @sp
        sty ed_cut              ; the line ends before the space
        bcs :+
@nosp:  lda ed_len              ; no space: the line as it is
        sta ed_cut
:       lda ed_line
        clc
        adc #1
        jsr insert_line
        bcs @end                ; (no room: the line ends there, as
        lda ed_len              ;  with RETURN)
        pha
        lda ed_cut
        sta ed_len
        jsr store_ed            ; the line so far
        pla
        sta ed_e
        lda #1
        sta dirty
        sta ed_new
        lda ins_at
        sta ed_line
        ldx #NOTE_LEN           ; the new line: "    > " (as ed_txt
        ldy ed_cut              ;  starts), the word, the character
        cpy ed_e
        beq @ch
        iny                     ; (past the space)
@mv:    cpy ed_e
        bcs @ch
        lda ed_txt,y
        sta ed_txt,x
        inx
        iny
        bne @mv
@ch:    lda ed_ch
        sta ed_txt,x
        inx
        stx ed_len
        stx ed_e
        lda #NOTE_LEN
        sta ed_a
        jmp @again
@end:   clc
@r:     rts

; insert_line: a line "    > " at A (the lines from A on move down):
; carry clear, ins_at; carry set: no room
insert_line:
        sta ins_at
        lda n
        cmp #MAXL
        bcs @full
        lda pool_p
        cmp #<(POOL_END-SLOT)
        lda pool_p+1
        sbc #>(POOL_END-SLOT)
        bcs @full
        ldx n
@sh:    cpx ins_at
        beq @put
        lda l_lo-1,x
        sta l_lo,x
        lda l_hi-1,x
        sta l_hi,x
        lda l_len-1,x
        sta l_len,x
        lda l_cl-1,x
        sta l_cl,x
        lda l_ch-1,x
        sta l_ch,x
        dex
        jmp @sh
@put:   lda #0                  ; a new line: no id
        sta l_cl,x
        sta l_ch,x
        lda pool_p
        sta l_lo,x
        sta lp
        lda pool_p+1
        sta l_hi,x
        sta lp+1
        lda #NOTE_LEN
        sta l_len,x
        tay
:       dey
        bmi :+
        lda txt_notep,y
        sta (lp),y
        jmp :-
:       jsr pool_next
        inc n
        clc
        rts
@full:  sec
        rts

; delete_line: line X out (the slot is not used again)
delete_line:
:       inx
        cpx n
        bcs :+
        lda l_lo,x
        sta l_lo-1,x
        lda l_hi,x
        sta l_hi-1,x
        lda l_len,x
        sta l_len-1,x
        lda l_cl,x
        sta l_cl-1,x
        lda l_ch,x
        sta l_ch-1,x
        jmp :-
:       dec n
        rts

        .popseg

; pool_next: the next slot
pool_next:
        lda pool_p
        clc
        adc #SLOT
        sta pool_p
        bcc :+
        inc pool_p+1
:       rts

; ---------------------------------------------------------------------------
; The lines: what each is

; line: X a line -> lp its text, A its length (kl too)
line:   lda l_lo,x
        sta lp
        lda l_hi,x
        sta lp+1
        lda l_len,x
        sta kl
        rts

; kind: X a line -> A its kind (X kept; lp, kl set): K_ITEM "[c]" with c
; a state; K_NOTE "    >"; K_CONT four spaces; else K_TEXT
kind:   jsr line
        cmp #3
        bcc @ni
        ldy #0
        lda (lp),y
        cmp #'['
        bne @ni
        ldy #2
        lda (lp),y
        cmp #']'
        bne @ni
        dey
        lda (lp),y
        cmp #'/'                ; 0.18's [/]: read as [<-] (written so
        bne :+                  ;  when saved)
        lda #PET_LARR
        sta (lp),y
:       jsr st_num
        bcc @ni
        lda #K_ITEM
        rts
@ni:    lda kl
        cmp #4
        bcc @text
        ldy #3
:       lda (lp),y
        cmp #' '
        bne @text
        dey
        bpl :-
        lda kl
        cmp #5
        bcc @cont
        ldy #4
        lda (lp),y
        cmp #'>'
        bne :+
        lda #K_NOTE
        rts
:       cmp #'^'
        bne @cont
        lda #K_RUN
        rts
@cont:  lda #K_CONT
        rts
@text:  lda #K_TEXT
        rts

; find_blank: X a line (kept): carry set when it has a blank, 4 or more
; underscores (bl_k 0: from bl_s to bl_e, past them), or an answer, a
; blank filled in: the text between two single underscores (bl_k 1: the
; first at bl_s, the second at bl_e); lp, kl set
find_blank:
        jsr line
        ldy #0
@u:     cpy kl
        bcs @no
        lda (lp),y
        cmp #PET_UNDER
        bne @un
        sty bl_s
:       iny
        cpy kl
        bcs :+
        lda (lp),y
        cmp #PET_UNDER
        beq :-
:       sty bl_e
        tya
        sec
        sbc bl_s
        cmp #4
        bcs @blank
        cmp #1                  ; (2 or 3: nothing)
        bne @u
:       cpy kl                  ; one: an answer, to the next
        bcs @no
        lda (lp),y
        cmp #PET_UNDER
        beq :+
        iny
        bne :-
:       sty bl_e
        lda #1
        sta bl_k
        sec
        rts
@blank: lda #0
        sta bl_k
        sec
        rts
@un:    iny
        bne @u
@no:    clc
        rts

; is_head: X a line (kept): carry set when it starts an entry: an item,
; or a line of text (not indented) with a blank
is_head:
        jsr kind
        cmp #K_ITEM
        beq @y
        cmp #K_TEXT
        bne @n
        jmp find_blank
@y:     sec
        rts
@n:     clc
        rts

; owner: X a line -> X the head of its entry (going up the indented
; lines), carry set; carry clear: none
owner:  jsr is_head
        bcs @r
        jsr kind
        cmp #K_CONT             ; (indented: K_CONT, K_NOTE, K_RUN)
        bcc @no
        txa
        beq @no
        dex
        jmp owner
@no:    clc
@r:     rts

; entry_end: X a head (kept) -> A the line after its entry (its indented
; lines)
entry_end:
        stx ee_h
:       inx
        cpx n
        bcs :+
        jsr kind
        cmp #K_CONT
        bcs :-
:       txa
        ldx ee_h
        rts

; note_of: X a head (kept) -> carry set, A its note's line (run_of: its
; run line)
run_of: lda #K_RUN
        .byte $2C
note_of:
        lda #K_NOTE
        sta ee_k
        jsr entry_end
        sta ee_e
:       inx
        cpx ee_e
        bcs @no
        jsr kind
        cmp ee_k
        bne :-
        txa
        ldx ee_h
        sec
        rts
@no:    ldx ee_h
        clc
        rts

; blank_of: X a head (kept) -> carry set, A the first of its lines with a
; blank (or an answer)
blank_of:
        jsr entry_end
        sta ee_e
@l:     jsr kind
        cmp #K_NOTE             ; (not in notes, run lines)
        bcs :+
        jsr find_blank
        bcs @y
:       inx
        cpx ee_e
        bcc @l
        ldx ee_h
        clc
        rts
@y:     txa
        ldx ee_h
        sec
        rts

; count: c_st, the items in each state
count:  lda #0
        ldx #NSTATES-1
:       sta c_st,x
        dex
        bpl :-
        ldx #0
@l:     cpx n
        bcs @r
        jsr kind
        cmp #K_ITEM
        bne :+
        ldy #1
        lda (lp),y
        jsr st_num
        stx cn_x
        tax
        inc c_st,x
        ldx cn_x
:       inx
        bne @l
@r:     rts

; ---------------------------------------------------------------------------
; The mouse, once a frame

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
@still: jsr wheel_poll          ; (the notches: wheel; the main loop's)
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
click:  lda mc_row
        bne @rows
        lda mc_col              ; the close box
        beq :+
        rts
:       lda #KEY_CLOSE
        jmp do_key
@rows:  cmp #BAR_ROW
        bne @list
        lda mc_btn
        cmp #MB_LEFT
        bne @rr
        ldx mc_col
        lda bar_key,x           ; a button (0: none)
        beq @rr
        jmp do_key
@rr:    rts
@list:  cmp #L_ROW
        bcc @r
        cmp #L_ROW+L_ROWS
        bcs @r
        sec
        sbc #L_ROW
        tay                     ; Y: the row in the list
        ldx mc_col
        cpx #SB_COL
        bne @line
        lda mc_btn
        cmp #MB_LEFT
        bne @r
        lda n
        cmp #L_ROWS+1
        bcc @r
        jmp sb_press
@line:  tya
        clc
        adc l_top
        cmp n
        bcs @r
        sta ck_l
        tax
        jsr owner
        bcc @r
        stx cur
        lda mc_btn
        cmp #MB_RIGHT
        bne @left
        jsr draw_list
        jmp menu_ptr
@left:  ldx ck_l                ; an item's box: its state
        jsr kind
        cmp #K_ITEM
        bne :+
        lda mc_col
        cmp #TX_COL+3
        bcs :+
        jmp k_cycle
:       ldx ck_l                ; its note
        jsr kind
        cmp #K_NOTE
        bne :+
        jmp k_note
:       cmp #K_RUN              ; its run line: run it
        bne :+
        jmp k_run
:       jsr find_blank          ; a blank, an answer
        bcc :+
        jmp edit_blank
:       jmp k_cycle             ; the item's line
@r:     rts

; ---------------------------------------------------------------------------
; Saving, quitting, opening

k_save: lda n
        bne :+
        lda #<txt_empty
        ldy #>txt_empty
        jmp msg_e
:       jmp save_list

        .pushseg
        .segment "HICODE"
; k_send: E, SEND: the list saved first when changed, then sent to the
; Ultimate's file system (common/usave.inc: NAME-REL-nnn.CHK, REL the
; release); the status line says the file's name, or
; why not
k_send: lda n
        bne :+
        lda #<txt_empty
        ldy #>txt_empty
        jmp msg_e
:       jsr put_build           ; (the "#BUILD" line changed: saved too)
        bcc :+
        lda #1
        sta dirty
:       lda dirty
        beq :+
        jsr save_list
        bcc :+
        rts                     ; (not saved: the drive's answer shown)
:       lda #<txt_sending
        ldy #>txt_sending
        jsr prompt
        lda #<fname
        ldx #>fname
        ldy flen
        jsr us_send
        bcc @sent
        cmp #US_E_NOULT
        bne :+
        lda #<txt_noult
        ldy #>txt_noult
        jmp msg_e
:       tax                     ; "NOT SENT: FOLDER 82,..."
        lda #<txt_notsent
        ldy #>txt_notsent
        jsr mt_start
        lda us_why_lo,x
        ldy us_why_hi,x
        jsr mt_fc
        ldx #0
:       cpx uci_sn
        bcs :+
        lda uci_st,x
        jsr mt_asc
        inx
        bne :-
:       lda #COL_EDIT
        ldx #MSG_LONG
        jmp mt_show
@sent:  lda #<txt_sent          ; "SENT: RELEASE-0.58-007.CHK" (the
        ldy #>txt_sent          ;  file's name only: with the folder, more
        jsr mt_start            ;  than 40 columns)
        ldx #0
:       cpx us_fnl
        bcs :+
        lda us_fn,x
        jsr mt_asc
        inx
        bne :-
:       lda #COL_BTN
        ldx #MSG_LONG
        jmp mt_show

; us_rewind, us_byte: the list's bytes for us_send, line by line, a
; RETURN after each
us_rewind:
        lda #0
        sta ub_l
        sta ub_p
        rts
us_byte:
        ldx ub_l
        cpx n
        bcs @end
        jsr line
        ldy ub_p
        cpy kl
        bcs @cr
        lda (lp),y
        inc ub_p
        clc
        rts
@cr:    lda #0
        sta ub_p
        inc ub_l
        lda #$0D
        clc
        rts
@end:   sec
        rts

; mt_start: msg_txt = the text at A/Y (fcode); mt_fc adds one, mt_asc a
; character (ASCII, the upper case set; X kept); mt_show: shown in colour
; A for X frames
mt_start:
        pha
        lda #0
        sta mt_i
        pla
mt_fc:  sta cp
        sty cp+1
        ldy #0
:       lda (cp),y
        beq :+
        jsr mt_put
        iny
        bne :-
:       rts
mt_asc: jsr scr_rev
mt_put: sty mt_y
        ldy mt_i
        cpy #38
        bcs :+
        sta msg_txt,y
        inc mt_i
:       ldy mt_i
        lda #0
        sta msg_txt,y
        ldy mt_y
        rts
mt_show:
        sta msg_col
        stx msg_t
        jmp msg_draw
        .popseg

        .pushseg
        .segment "HICODE"
; k_quit: saved first when changed (could not: stays, the drive's answer
; shown; Q again quits without)
k_quit: jsr ask_save
        bcs :+
        rts
:       lda nest                ; (opened from HOME.CHK: back to it)
        beq :+
        jmp nest_up
:       jmp quit

; k_open: another list from the chooser (saved first when changed)
k_open: jsr ask_save
        bcs :+
        rts
:       jsr choose
        bcs @r
        ldx ch_olen             ; its name
        beq @r
        cpx #NAME_MAX+1
        bcs @long
        stx flen
:       dex
        bmi :+
        lda ch_out,x
        sta fname,x
        jmp :-
:       lda ch_drive
        sta drive
        ldx ch_sel              ; its type: SEQ written as SEQ, else USR
        lda ch_t1,x
        cmp #'S'
        beq :+
        lda #'U'
:       sta ftype
        jsr draw_name
        jmp load_list
@long:  lda #<txt_long
        ldy #>txt_long
        jmp msg_e
@r:     rts

; ask_save: before the list goes (quit, another list, a program run):
; saved when changed. Carry set: it may go; clear: the save failed (the
; drive's answer shown), stay; the next try goes without saving (unless
; it changed again)
ask_save:
        lda dirty
        beq @go
        lda sv_fail
        bne @go
        jsr save_list
        bcc @go
        inc sv_fail
        clc
        rts
@go:    lda #0
        sta sv_fail
        sec
        rts

; keys_up: wait until no key is held (at most about a second), the keys
; typed forgotten
keys_up:
        ldx #0
        ldy #0
@k:     lda #0
        sta CIA1_PRA
        lda CIA1_PRB
        cmp #$FF
        beq @up
        dex
        bne @k
        dey
        bne @k
@up:    lda #$7F
        sta CIA1_PRA
        lda #0
        sta NDX
        rts

; choose: the file chooser; carry set: cancelled. The screen drawn again
choose: jsr irq_off
        lda drive
        sta ch_drive
        jsr chooser             ; (in our font: its skin is ours)
        php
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

        .popseg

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

        .pushseg
        .segment "HICODE"
; ---------------------------------------------------------------------------
; Running a program (CHECKLIST as a shell: docs/SHELL.md, docs/RUNNING.md)

; k_run: R, RUN in the pop-up, a click on a run line: the program the
; cursor's entry names ("    ^NAME ARGS"), run through the launcher with
; CHECKLIST to come back to; the list saved first when changed
k_run:  ldx cur
        cpx #$FF
        beq @none
        jsr run_of
        bcs :+
@none:  lda #<txt_norun
        ldy #>txt_norun
        jmp msg_e
:       sta ru_l
        jsr ask_save            ; (not saved: stays; R again runs)
        bcs :+
        rts
:       ldx ru_l                ; the command line: after "^", spaces
        jsr line                ;  skipped, into BUF (capitals as file
        ldy #5                  ;  names have them)
:       cpy kl
        bcs @none
        lda (lp),y
        cmp #' '
        bne :+
        iny
        bne :-
:       ldx #0
@cp:    cpy kl
        bcs @end
        lda (lp),y
        cmp #$C1                ; (shifted letters: A-Z)
        bcc :+
        cmp #$DB
        bcs :+
        and #$7F
:       sta BUF,x
        inx
        iny
        cpx #BK_AT-1
        bcc @cp
@end:   lda #0
        sta BUF,x
        ldx #0                  ; the name: up to a space (COUNT there)
:       lda BUF,x
        beq :+
        cmp #' '
        beq :+
        inx
        bne :-
:       txa
        beq @none
        stx COUNT
        stx ru_n
        jsr nest_run            ; (CHECKLIST NAME: the list opened here)
        bcs :+
        rts
:       ldx ru_n
        jsr find_prog           ; (checkfind.inc: its drive and path)
        bcc :+
        rts
:       lda k_len
        sta ru_n
        lda #'C'                ; where to come back to: the list's drive,
        sta BUF+BK_AT           ;  type and name past the command line
        lda #'K'
        sta BUF+BK_AT+1
        lda drive
        sta BUF+BK_AT+2
        lda ftype               ; (bit 7: opened from HOME.CHK)
        ora nest
        sta BUF+BK_AT+3
        lda flen
        sta BUF+BK_AT+4
        ldx #NAME_MAX-1
:       lda fname,x
        sta BUF+BK_AT+5,x
        dex
        bpl :-
        jsr bk_sum
        sta BUF+BK_AT+BK_LEN-1
        lda mydrv               ; the program comes back to CHECKLIST
        jsr sh_self             ;  (from its drive)
        lda cur                 ; the place in the list
        sta k_state
        lda l_top
        sta k_state+1
        jsr sys_back            ; the machine as BASIC knows it
        ldx #0                  ; "RUNNING NAME"
:       lda txt_runp,x
        beq :+
        jsr CHROUT
        inx
        bne :-
:       ldy #0
:       cpy ru_n
        beq :+
        lda BUF,y
        jsr CHROUT
        iny
        bne :-
:       lda #KEY_RETURN
        jsr CHROUT
        ldx #$FA                ; a fresh stack for BASIC
        txs
        jmp sh_run

; nest_run: BUF's line is CHECKLIST NAME: that list opened, no program
; run, and Q comes back to HOME.CHK (nest); carry set: another line
nest_run:
        cpx #txt_self_len
        bne @no
        lda BUF,x
        beq @no
:       dex
        bmi @it
        lda BUF,x
        cmp txt_self,x
        beq :-
@no:    sec
        rts
@it:    ldx #txt_self_len       ; a space, quote, comma, slash: as a
:       inx                     ;  command line, by the program
        lda BUF,x
        beq :+
        cmp #'-'
        bcc @no
        cmp #'/'
        beq @no
        cpx #txt_self_len+1+NAME_MAX
        bcc :-
        rts
:       txa
        sec
        sbc #txt_self_len+1
        beq @no
        sta flen
        tay
:       lda BUF+txt_self_len,y
        sta fname-1,y
        dey
        bne :-
        lda #$80
        sta nest
nest_ld:
        lda #'U'
        sta ftype
        jsr draw_name
        jsr load_list
        clc
        rts

; nest_up: Q in a list opened from HOME.CHK: HOME.CHK again
nest_up:
        lda #0
        sta nest
        lda mydrv
        sta drive
        ldy #txt_home_len
        ldx #txt_home-txt_deflt
        jsr set_deflt
        jmp nest_ld
        .pushseg
        .segment "CODE"
txt_self: .byte "CHECKLIST"
txt_self_len = * - txt_self
txt_key:     .byte 13, "PRESS A KEY", 0
        .popseg

; read_build: bd_name (bd_len) = the name of the disk in the drive
; CHECKLIST came from (the build: RUN64 and its time), from the header
; of a listing that matches no file ($:Q#Q: two lines, quick); none: 0
read_build:
        lda drive
        pha
        lda mydrv
        sta drive
        lda #0
        sta bd_len
        jsr SETNAM
        jsr cmd_open
        bcs @out
        lda #5
        ldx #<bd_dir
        ldy #>bd_dir
        jsr SETNAM
        lda #LF_FILE
        ldx drive
        ldy #0
        jsr SETLFS
        jsr OPEN
        bcs @cl
        ldx #LF_FILE
        jsr CHKIN
        bcs @cl
        lda #6                  ; the load address, link, line number
        sta bd_i
:       jsr CHRIN
        dec bd_i
        bne :-
        lda #24                 ; up to the quote
        sta bd_i
:       jsr READST
        bne @cl
        jsr CHRIN
        cmp #'"'
        beq @nm
        dec bd_i
        bne :-
        beq @cl
@nm:    jsr READST
        bne @cl
        jsr CHRIN
        cmp #'"'
        beq @cl
        ldx bd_len
        cpx #16
        bcs @cl
        sta bd_name,x
        inc bd_len
        bne @nm
@cl:    jsr CLRCHN
        lda #LF_FILE
        jsr CLOSE
        jsr read_status         ; (62 for the pattern: as expected)
        jsr cmd_close
@out:   pla
        sta drive
:       ldx bd_len              ; trailing spaces off
        beq :+
        lda bd_name-1,x
        cmp #' '
        bne :+
        dec bd_len
        bne :-
:       rts

; put_build: the line "#BUILD NAME Dn Vv.vv" (the disk's name, the drive
; CHECKLIST came from, its version) put in the list: the one there
; updated, else a new first line. Carry set when the list changed
put_build:
        ldx #0
:       lda bd_head,x           ; "#BUILD "
        sta bd_txt,x
        inx
        cpx #7
        bne :-
        ldy #0
:       cpy bd_len              ; the name, its letters as capitals
        beq :++
        lda bd_name,y
        cmp #$41
        bcc :+
        cmp #$5B
        bcs :+
        ora #$80
:       sta bd_txt,x
        inx
        iny
        bne :--
:       lda #' '
        sta bd_txt,x
        inx
        lda #$C4                ; D
        sta bd_txt,x
        inx
        lda mydrv               ; the drive, in decimal
        ldy #'0'-1
        sec
:       iny
        sbc #10
        bcs :-
        adc #'0'+10
        pha
        cpy #'0'
        beq :+
        tya
        sta bd_txt,x
        inx
:       pla
        sta bd_txt,x
        inx
        ldy #0
:       lda bd_ver,y            ; " V0.04"
        beq :+
        sta bd_txt,x
        inx
        iny
        bne :-
:       stx bd_tl
        ldx #0                  ; the line there?
@f:     cpx n
        bcs @ins
        jsr line                ; (A: its length)
        cmp #6
        bcc @nx
        ldy #5
:       lda (lp),y
        cmp bd_head,y
        bne @nx
        dey
        bpl :-
        lda kl                  ; the same already?
        cmp bd_tl
        bne @put
        tay
:       dey
        bmi @same
        lda (lp),y
        cmp bd_txt,y
        beq :-
@put:   lda bd_tl
        sta l_len,x
        tay
:       dey
        bmi :+
        lda bd_txt,y
        sta (lp),y
        jmp :-
:       sec
        rts
@same:  clc
        rts
@nx:    inx
        bne @f
@ins:   lda #0                  ; a new first line (no room: none)
        jsr insert_line
        bcs @same
        lda cur                 ; the cursor and the view move with it
        cmp #$FF
        beq :+
        inc cur
:       lda l_top
        beq :+
        inc l_top
:       ldx #0
        jsr line
        jmp @put

; ---------------------------------------------------------------------------
; The answers file (NAME.ANS) and the user's own items

; ck_line: X a line (kept) -> ck_lo/ck_hi, the sum of its text (rotated
; left, each byte EORed in; never 0); lp, kl set
ck_line:
        jsr line
        lda #0
        sta ck_lo
        sta ck_hi
        tay
@l:     cpy kl
        bcs @e
        asl ck_lo
        rol ck_hi
        lda ck_lo
        adc #0
        eor (lp),y
        sta ck_lo
        iny
        bne @l
@e:     lda ck_lo
        ora ck_hi
        bne :+
        inc ck_lo
:       rts

; hex_out: A as two hex digits (CHROUT)
hex_out:
        pha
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
        jmp CHROUT

; hex_in: two hex digits at rb,X -> A, X past them; hx_bad set if not
hex_in: jsr @d
        asl a
        asl a
        asl a
        asl a
        sta hx_v
        jsr @d
        ora hx_v
        rts
@d:     lda rb,x
        inx
        and #$7F                ; ($C1-$C6: A-F too)
        sec
        sbc #'0'
        cmp #10
        bcc @ok
        sbc #7
        cmp #10
        bcc @no
        cmp #16
        bcc @ok
@no:    inc hx_bad
        lda #0
@ok:    rts

; ans_name: nbuf (nlen) = the answers file's name: the list's with the
; extension ANS (RELEASE.CHK: RELEASE.ANS; none: .ANS added, the name cut
; to fit 16)
ans_name:
        jsr name_cp
        ldx nlen                ; a "." in the last four
        ldy #4
:       dex
        bmi @app
        lda nbuf,x
        cmp #'.'
        beq @ext
        dey
        bne :-
@app:   ldx nlen
        cpx #NAME_MAX-3
        bcc :+
        ldx #NAME_MAX-4
:       lda #'.'
        sta nbuf,x
@ext:   ldy #0
:       inx
        lda txt_ansx,y
        sta nbuf,x
        iny
        cpy #3
        bne :-
        inx
        stx nlen
        rts

; load_ans: the answers file read, its lines applied to the list just
; read (ans_rec); none there: nothing
load_ans:
        jsr ans_name
        lda #0
        jsr SETNAM
        jsr cmd_open
        bcs @r
        lda #1                  ; "0:NAME.ANS,U"
        sta try_usr
        lda #0
        sta wmode
        jsr set_name
        lda #LF_FILE
        ldx drive
        ldy #LF_FILE
        jsr SETLFS
        jsr OPEN
        bcs @cl
        jsr read_status         ; (62: none)
        bcs @cl
        ldx #LF_FILE
        jsr CHKIN
        bcs @cl
        lda #0
        sta rb_n
@rd:    jsr CHRIN
        cmp #$0D
        bne :+
        jsr ans_rec
        lda #0
        sta rb_n
        beq @st
:       ldx rb_n
        cpx #RB_MAX
        bcs @st
        sta rb,x
        inc rb_n
@st:    jsr READST
        beq @rd
        jsr ans_rec             ; (a last line without a RETURN)
@cl:    jsr close_file
@r:     rts

; ans_rec: a line of the answers file (rb, rb_n) applied: "=IIIIOO TEXT"
; the list's line IIII (at OO among them, else the first with that id)
; becomes TEXT; "+IIIIOO TEXT" a line of the user's own after that line
; (and the user's lines already after it; 000000: at the top). A line
; that is not found: counted in ans_drop
ans_rec:
        lda rb_n
        bne :+
        rts
:       cmp #8
        bcc @bad
        lda rb+7
        cmp #' '
        bne @bad
        lda #0
        sta hx_bad
        ldx #1
        jsr hex_in
        sta r_ch
        jsr hex_in
        sta r_cl
        jsr hex_in
        sta r_oi
        lda hx_bad
        bne @bad
        lda rb
        cmp #'='
        beq @eq
        cmp #'+'
        bne @bad
        ldx #0
        lda r_cl
        ora r_ch
        beq @skip
        jsr find_rec
        bcc @bad
        inx
@skip:  cpx n
        bcs @ins
        lda l_cl,x
        ora l_ch,x
        bne @ins
        inx
        bne @skip
@ins:   txa
        jsr insert_line
        bcs @bad
        ldx ins_at
        bcc @put
@eq:    jsr find_rec
        bcc @bad
@put:   jsr line
        lda rb_n
        sec
        sbc #8
        cmp #LINE_MAX+1
        bcc :+
        lda #LINE_MAX
:       sta l_len,x
        tay
:       dey
        bmi :+
        lda rb+8,y
        sta (lp),y
        jmp :-
:       rts
@bad:   inc ans_drop
        rts

; find_rec: X = the list's line with the id r_cl/r_ch: the one at place
; r_oi among the list's own lines if it has it, else the first; carry
; clear: none
find_rec:
        ldx #0
        ldy #0
@a:     cpx n
        bcs @any
        lda l_cl,x
        ora l_ch,x
        beq @nx                 ; (the user's own: not counted)
        cpy r_oi
        bne @c
        lda l_cl,x
        cmp r_cl
        bne @any
        lda l_ch,x
        cmp r_ch
        bne @any
        sec
        rts
@c:     iny
@nx:    inx
        bne @a
@any:   ldx #0
@b:     cpx n
        bcs @no
        lda l_cl,x
        cmp r_cl
        bne :+
        lda l_ch,x
        cmp r_ch
        beq @y
:       inx
        bne @b
@no:    clc
        rts
@y:     sec
        rts

; cut_list: a list too long: the lines from the last entry that starts by
; MAXR on dropped; lcut = the lines kept, the warning on the status line
; for as long as the list is open (count_t)
cut_list:
        ldx #MAXR
@b:     dex
        beq @at
        jsr kind
        cmp #K_CONT             ; (an indented line: its entry's)
        bcs @b
@at:    txa
        bne :+
        lda #MAXR               ; (no entry start: cut at MAXR)
:       sta n
        sta lcut
        rts

; count_t: count; a list cut (lcut): the warning on the status line instead
; of the counts, until another list is opened (returns past draw_summary)
count_t:
        jsr count
        jsr draw_tick
        lda lcut
        bne :+
        rts
:       pla
        pla
        lda #<txt_cut
        ldy #>txt_cut
        jsr mt_start
        lda lcut
        jsr mt_dec
        lda #<txt_cut2
        ldy #>txt_cut2
        jsr mt_fc
        lda #COL_EDIT
        ldx #0                  ; (no time: it stays)
        jmp mt_show

; ans_msg: answers dropped (their lines gone from the list): said once
ans_msg:
        lda ans_drop
        beq @r
        lda #<txt_drop
        ldy #>txt_drop
        jsr mt_start
        lda ans_drop
        jsr mt_dec
        lda #COL_EDIT
        ldx #MSG_LONG
        jmp mt_show
@r:     rts

; mt_dec: A (0-255) in decimal added to the message (mt_asc)
mt_dec: sta md_v
        lda #0
        sta md_f
        ldy #2
@d:     ldx #'0'-1
        lda md_v
        sec
:       inx
        sbc md_p,y
        bcs :-
        adc md_p,y
        sta md_v
        txa
        cpy #0
        beq @o
        cmp #'0'
        bne @o
        ldx md_f
        beq @s
@o:     jsr mt_asc
        inc md_f
@s:     dey
        bpl @d
        rts

; k_add: A, NEW ITEM in the pop-up: an item of the user's own after the
; cursor's entry, "[ ] + " and the text typed (as a note is)
k_add:  lda cur
        sta ed_cur
        cmp #$FF
        bne :+
        lda n                   ; (no entry: at the end)
        jmp @at
:       tax
        jsr entry_end
@at:    jsr insert_line
        bcc :+
        lda #<txt_noroom
        ldy #>txt_noroom
        jmp msg_e
:       ldy #NOTE_LEN-1
:       lda txt_newp,y
        sta (lp),y
        dey
        bpl :-
        lda ins_at
        sta cur
        tax
        lda #1
        sta ed_new
        lda #<txt_newi
        ldy #>txt_newi
        jmp note_ed

; k_del: DEL: the cursor's entry gone, if it is an item of the user's own
; (asked first); the list's own items stay
k_del:  ldx cur
        cpx #$FF
        beq @r
        lda l_cl,x
        ora l_ch,x
        bne @no
        jsr kind
        cmp #K_ITEM
        bne @no
        lda #<txt_delq
        ldy #>txt_delq
        jsr ask
        cmp #'Y'
        bne @st
        ldx cur                 ; the entry: its lines
        jsr entry_end
        sec
        sbc cur
        sta dl_n
:       ldx cur
        jsr delete_line
        dec dl_n
        bne :-
        lda cur                 ; the cursor: the next entry, else the
        jsr head_from           ;  one before, else none
        bcs @set
        lda n
        beq @none
        sec
        sbc #1
        jsr head_back
        bcs @set
@none:  lda #$FF
@set:   sta cur
        jmp changed
@no:    lda #<txt_nodel
        ldy #>txt_nodel
        jmp msg_e
@st:    jmp status_back
@r:     rts

; ask: the question at A/Y on the status line: A = Y, N or RUN/STOP (a
; click: RUN/STOP); the keys let go before going on
ask:    jsr prompt
        lda #0
        sta NDX
@w:     jsr tick
        bcs @stop
        jsr GETIN
        cmp #'Y'
        beq @a
        cmp #'N'
        beq @a
        cmp #KEY_STOP
        bne @w
@stop:  lda #KEY_STOP
@a:     pha
        jsr keys_up
        pla
        rts

; bk_sum: A = the sum over BUF+BK_AT's record (but its last byte)
bk_sum: lda #$A5
        ldx #BK_LEN-2
        clc
:       adc BUF+BK_AT,x
        dex
        bpl :-
        rts

; back_in: at the start, back from a program: the list's name, drive and
; type from BUF+BK_AT (back 1); not there (the program used BUF): the
; default list (back 2)
; read_first: a program left a text on the screen: a key first
read_first:
        ldx #0                  ; it left a text (INFO, HELLO: apps clear
:       lda SCREEN+80,x         ;  the screen): read first, till a key
        ora SCREEN+$150,x
        cmp #' '
        bne @text
        inx
        bne :-
        beq @go
@text:  ldx #0
:       lda txt_key,x
        beq :+
        jsr CHROUT
        inx
        bne :-
:       sta NDX                 ; (A 0: nothing typed yet)
:       jsr GETIN
        beq :-
@go:    rts

back_in:
        jsr read_first
        lda k_err               ; how it ended (the launcher's)
        sta bk_err
        lda #$FF
        sta k_err
        lda #'U'
        sta ftype
        lda mydrv
        sta drive
        lda #0
        sta flen
        lda #2
        sta back
        lda BUF+BK_AT
        cmp #'C'
        bne @r
        lda BUF+BK_AT+1
        cmp #'K'
        bne @r
        jsr bk_sum
        cmp BUF+BK_AT+BK_LEN-1
        bne @r
        lda BUF+BK_AT+4
        beq @r
        cmp #NAME_MAX+1
        bcs @r
        sta flen
        ldx #NAME_MAX-1
:       lda BUF+BK_AT+5,x
        sta fname,x
        dex
        bpl :-
        lda BUF+BK_AT+2
        sta drive
        lda BUF+BK_AT+3
        and #$7F
        sta ftype
        eor BUF+BK_AT+3
        sta nest
        dec back
@r:     rts

; back_at: after the list is read again: the cursor and the first row as
; they were; how the program ended, when not well
back_at:
        lda back
        cmp #2
        bne :+
        lda #<txt_lost
        ldy #>txt_lost
        jmp msg_e
:       lda k_state
        cmp n
        bcs :+
        sta cur
        lda k_state+1
        sta l_top
        jsr draw_list
:       lda bk_err
        cmp #$80                ; READY: well
        beq @r
        cmp #$F0
        bcc @err
        lda #<txt_notld         ; "NOT LOADED: NAME"
        ldy #>txt_notld
        jsr mt_start
        ldx #0
:       cpx k_len
        bcs :+
        lda BUF,x
        jsr mt_asc
        inx
        bne :-
:       jmp @show
@err:   lda #<txt_ended         ; "IT ENDED WITH AN ERROR: nn"
        ldy #>txt_ended
        jsr mt_start
        lda bk_err
        ldx #'0'-1
        sec
:       inx
        sbc #10
        bcs :-
        adc #'0'+10
        pha
        txa
        jsr mt_asc
        pla
        jsr mt_asc
@show:  lda #COL_EDIT
        ldx #MSG_LONG
        jmp mt_show
@r:     rts

; rx_keep: CHECKLIST, as loaded (TXTTAB-VARTAB), kept in the REU under its
; SHELL_FILE when xdos64 has an REU (as Minibench and CLI do): the
; launcher then brings it back from there instead of loading it
rx_keep:
        lda XSIG                ; (no xdos64: no REU, nothing put)
        cmp #'X'
        bne @r
        lda XSIG+1
        cmp #'U'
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
        xcall "rx_put"          ; (no REU: carry set, nothing kept)
@r:     rts
        .popseg

; quit: the machine as it was; back to BASIC (and the shell)
quit:   jsr sh_leave            ; (to the shell that started this one)
        jmp sys_quit

        .pushseg                ; the tiny preferences (prefs.inc) past
        .segment "HICODE"       ;  the font: CODE is full (the quit's TV)
        .include "prefs.inc"
        .popseg
APP_QUITFX = $7000              ; the TV off on quitting: 6 pages lent (past HIGH)
        .include "app.inc"
SH_HICODE = 1                   ; (CODE is full: the font is at $2000)
HM_NOCODE = 1
        .include "home.inc"     ; (home's names only)
        .include "launcher.inc" ; (the shell's part: sh_start, sh_run ...)
        .segment "CODE"

; ---------------------------------------------------------------------------
; The screen

; draw_screen: the paper, the title bar, the buttons, the list, the
; status line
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
        ldx #39
:       lda #CH_STRIPES
        sta SCREEN,x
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
.ifdef FEEDBACK
        jsr fb_icon             ; the @ in the title bar's corner
.endif
        lda #<bar
        ldy #>bar
        jsr draw_bar
        jsr draw_name
        inc follow
        jsr draw_list
        jmp status_back

; draw_bar: the text at A/Y (ASCII) as buttons on row 1: {K the key K
; (the next letter in the key's colour), ~K the key K (not shown); a
; space the paper, no key. The keys by column in bar_key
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

; draw_name: the file's name at the right of the button bar, and * when
; changed
draw_name:
        ldx #BAR_ROW
        ldy #NAME_COL
        jsr at
        ldy #TX_W+TX_COL-NAME_COL
:       lda #CH_BLOCK
        sta (dp),y
        lda #COL_PAPER
        sta (ep),y
        dey
        bpl :-
        lda #TX_W+TX_COL-1      ; the name ends at column 37
        sec
        sbc flen
        tay
        ldx #BAR_ROW
        jsr at
        lda #COL_PAPER
        sta pcol
        ldx #0
:       cpx flen
        beq :+
        lda fname,x
        jsr scr_rev
        jsr putc
        inx
        bne :-
:       lda dirty
        beq :+
        lda #CH_STAR
        jsr putc
:       rts

; draw_list: the lines from l_top, the cursor's entry lit; after a move
; the entry on the screen (follow); the scroll bar
draw_list:
        lda #0
        sta redraw
        lda n                   ; the top within the list
        sec
        sbc #L_ROWS
        bcs :+
        lda #0
:       cmp l_top
        bcs :+
        sta l_top
:       lda #0
        sta sel_e
        ldx cur
        cpx #$FF
        beq @rows
        jsr entry_end
        sta sel_e
        lda follow
        beq @rows
        lda #0
        sta follow
        lda sel_e               ; its end, then its head, on the screen
        sec
        sbc #1
        jsr show_line
        lda cur
        jsr show_line
@rows:  ldx #0
:       stx dl_i
        jsr draw_row
        ldx dl_i
        inx
        cpx #L_ROWS
        bne :-
        jmp sb_draw

; show_line: line A on the screen (l_top moved if not)
show_line:
        cmp l_top
        bcs :+
        sta l_top
        rts
:       sec
        sbc #L_ROWS-1
        bcc :+
        cmp l_top
        bcc :+
        sta l_top
:       rts

; draw_row: row X of the list (the line l_top + X)
draw_row:
        stx dr_r
        txa
        clc
        adc #L_ROW
        sta dr_sr
        tax
        ldy #0
        jsr at
        ldy #SB_COL-1           ; blank first
:       lda #CH_BLOCK
        sta (dp),y
        lda #COL_PAPER
        sta (ep),y
        dey
        bpl :-
        lda dr_r
        clc
        adc l_top
        bcs @r
        cmp n
        bcc :+
@r:     rts
:       tax
        stx dr_l
        lda #COL_PAPER          ; the cursor's entry lit
        cpx cur
        bcc :+
        cpx sel_e
        bcs :+
        lda #COL_SEL
:       sta dr_c
        jsr kind
        sta dr_k
        lda kl
        sta dr_n
        lda #0
        sta dr_ed
        lda editing             ; the line being typed: as typed
        beq :+
        cpx ed_line
        bne :+
        inc dr_ed
        lda #<ed_txt
        sta lp
        lda #>ed_txt
        sta lp+1
        lda ed_len
        sta dr_n
:       ldx dr_sr
        ldy #TX_COL
        jsr at
        jsr is_rule             ; a heading's line
        bcc @text
        sta dr_g
        ldy #0
:       cpy dr_n
        bcs @kinds
        cpy #TX_W
        bcs @kinds
        lda dr_g
        sta (dp),y
        lda dr_c
        sta (ep),y
        iny
        bne :-
@text:  ldy #0
:       cpy dr_n
        bcs @kinds
        cpy #TX_W
        bcs @kinds
        lda (lp),y
        jsr pet2f
        sta (dp),y
        lda dr_c
        sta (ep),y
        iny
        bne :-
@kinds: lda dr_k                ; an item: its box in its state's colour
        cmp #K_ITEM
        bne @note
        ldy #1
        lda (lp),y
        jsr st_num
        tax
        lda st_col,x
        ldy #2
:       sta (ep),y
        dey
        bpl :-
        bmi @ans
@note:  cmp #K_RUN              ; a run line: the sign, the command
        bne :+
        ldy #4
        lda dr_ed
        bne @rc
        lda #CH_RUNS
        sta (dp),y
@rc:    lda #COL_KEY
        sta dr_nc
        bne @nc
:       cmp #K_NOTE             ; a note: its text
        bne @ans
        lda #COL_NOTE
        sta dr_nc
@nc:    ldy #4
:       cpy dr_n
        bcs @ed
        cpy #TX_W
        bcs @ed
        lda dr_nc
        sta (ep),y
        iny
        bne :-
@ans:   lda dr_ed               ; an answer (not while typed)
        bne @ed
        ldx dr_l
        jsr find_blank
        bcc @ed
        lda bl_k
        beq @ed
        ldy bl_s                ;  (its underscores shown as paper)
        lda #CH_BLOCK
        sta (dp),y
        ldy bl_e
        cpy #TX_W
        bcs :+
        sta (dp),y
:       ldy bl_s
:       cpy #TX_W
        bcs @ed
        lda #COL_ANS
        sta (ep),y
        cpy bl_e
        iny
        bcc :-
@ed:    lda dr_ed               ; being typed: the part typed, the cursor
        beq @done
        ldy ed_a
:       cpy ed_e
        bcs :+
        cpy #TX_W
        bcs @done
        lda #COL_EDIT
        sta (ep),y
        iny
        bne :-
:       ldy le_pos              ; the cursor (lineed.inc)
        cpy #TX_W
        bcs @done
        lda #COL_PAPER          ;  (a white cell: the line is yellow
        sta (ep),y              ;  and cyan)
@done:  rts

; is_rule: carry set when the line at lp (dr_n) is all '-' (A = CH_HLINE)
; or all '=' (A = CH_STRIPES), 2 or more
is_rule:
        lda dr_n
        cmp #2
        bcc @no
        ldy #0
        lda (lp),y
        cmp #'-'
        beq :+
        cmp #'='
        bne @no
:       sta ir_c
        ldy dr_n
        dey
:       lda (lp),y
        cmp ir_c
        bne @no
        dey
        bpl :-
        lda ir_c
        cmp #'-'
        beq :+
        lda #CH_STRIPES
        sec
        rts
:       lda #CH_HLINE
        sec
        rts
@no:    clc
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
        bcc @a40                ; $5B-$5F: [ \ ] ^ _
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
; The status line: the counts, messages, questions

; status_back: no message: the counts
status_back:
        lda #0
        sta msg_t
; draw_summary: [x]n[/]n[!]n[?]n[*]n[-]n[ ]n
draw_summary:
        jsr count_t             ; (a list cut: the warning instead)
        ldx #39
:       lda #CH_BLOCK
        sta SCREEN+STA_ROW*40,x
        lda #COL_BTN
        sta COLRAM+STA_ROW*40,x
        dex
        bpl :-
        ldx #STA_ROW
        ldy #1
        jsr at
        lda #0
        sta sm_i
@st:    ldx sm_i
        lda sm_ord,x
        sta sm_s
        tax
        lda st_col,x
        sta pcol
        lda #fbyte('[')
        jsr putc
        ldx sm_s
        lda st_f,x
        jsr putc
        lda #fbyte(']')
        jsr putc
        lda #COL_BTN            ; (no space: seven counts in 38, the
        sta pcol                ;  brackets between them)
        ldx sm_s
        lda c_st,x
        jsr put_dec
        inc sm_i
        lda sm_i
        cmp #NSTATES
        bne @st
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

; prompt: the text at A/Y on the status line until it is replaced
prompt: jsr msg_e
        lda #0
        sta msg_t
        rts

; msg_tick: once a frame: a message's time; at its end the counts again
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

; ---------------------------------------------------------------------------
        .segment "HICODE"       ; (past the font: checklist.cfg)
; The scroll bar (column 39, rows 2-23, as KLANG's and Minibench's:
; docs/GUI.md): the arrows scroll a line, the track a page, both repeating
; while held; the thumb is dragged. Scrolling does not move the cursor.

; sb_geom: sb_max (the highest top), sb_size, sb_room, sb_pos
sb_geom:
        lda n
        sec
        sbc #L_ROWS
        bcc @none
        beq @none
        sta sb_max
        lda #<(SB_TRACK*L_ROWS) ; the size: the track x the screen's
        sta dv                  ;  share of the list (at least 1)
        lda #>(SB_TRACK*L_ROWS)
        sta dv+1
        lda n
        jsr sb_div
        bne :+
        lda #1
:       sta sb_size
        lda #SB_TRACK
        sec
        sbc sb_size
        sta sb_room
        lda #0                  ; the place: room x top / max
        sta dv
        sta dv+1
        ldx sb_room
        beq @div
:       lda dv
        clc
        adc l_top
        sta dv
        bcc :+
        inc dv+1
:       dex
        bne :--
@div:   lda sb_max
        jsr sb_div
        cmp sb_room
        bcc :+
        lda sb_room
:       sta sb_pos
        rts
@none:  lda #0
        sta sb_max
        sta sb_pos
        lda #SB_TRACK
        sta sb_size
        rts

; sb_div: A = dv / A (the answer under 256)
sb_div: sta dvd2
        ldx #0
:       lda dv
        sec
        sbc dvd2
        tay
        lda dv+1
        sbc #0
        bcc :+
        sta dv+1
        sty dv
        inx
        bne :-
:       txa
        rts

; sb_draw: the bar, when the list is longer than the screen
sb_draw:
        lda n
        cmp #L_ROWS+1
        bcs :+
        rts                     ; (the column blank: draw_row)
:       jsr sb_geom
        ldx #0                  ; X: the row in the list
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

; sb_press: the button down on the bar, Y its row in the list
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

; sb_step: a step of sb_m: 1 a line up, 2 down, 3 a page up, 4 down
sb_step:
        lda l_top
        ldx sb_m
        cpx #3
        bcs @page
        cpx #1
        bne @dn
        cmp #0
        beq @r
        sec
        sbc #1
        jmp sb_set
@dn:    cmp sb_max
        bcs @r
        clc
        adc #1
        jmp sb_set
@page:  bne @pdn
        sec
        sbc #L_ROWS-1
        bcs sb_set
        lda #0
        beq sb_set
@pdn:   clc
        adc #L_ROWS-1
        bcs :+
        cmp sb_max
        bcc sb_set
:       lda sb_max
        jmp sb_set
@r:     rts

; sb_set: the list's top = A (redraw: it moved)
sb_set: cmp l_top
        beq :+
        sta l_top
        inc redraw
        jsr sb_geom
:       rts

; wh_scroll: the wheel's notches (wheel, from tick) scroll the list, 3
; lines a notch (docs/GUI.md, Mouse: the wheel); as the scroll bar, the
; cursor stays. Only in the main loop: a notch while a line is edited, a
; menu or a question is open is let go
wh_scroll:
        lda wheel
        beq @r
        jsr sb_geom             ; (sb_max: the highest top)
        lda l_top
        ldx sb_max
        jsr wheel_top
        jmp sb_set
@r:     rts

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

; sb_drag: the thumb follows the pointer (as far as it goes), the list
; with it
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
:       sta sb_tt               ; top: the cell x max / room, the nearest
        lda #0
        sta dv
        sta dv+1
        ldx sb_tt
        beq @div
:       lda dv
        clc
        adc sb_max
        sta dv
        bcc :+
        inc dv+1
:       dex
        bne :--
@div:   lda sb_room
        beq :+
        lsr a
        clc
        adc dv
        sta dv
        bcc :+
        inc dv+1
:       lda sb_room
        beq :+
        jsr sb_div
        cmp sb_max
        bcc :++
:       lda sb_max
:       jmp sb_set

; ---------------------------------------------------------------------------
; Files

; load_list: the list fname read from the drive into lines; the cursor on
; the first item still open
load_list:
        lda #0
        sta lcut
        sta ans_drop
        sta n
        sta dirty
        sta l_top
        lda #$FF
        sta cur
        lda #<POOL
        sta pool_p
        lda #>POOL
        sta pool_p+1
        lda #<txt_reading
        ldy #>txt_reading
        jsr prompt
        jsr name_cp
        lda #0
        sta wmode
        jsr SETNAM              ; the command channel
        jsr cmd_open
        bcc :+
        jmp @drv
:       lda #0                  ; as named (SEQ), then as a USR file
        sta try_usr
@open:  jsr set_name
        lda #LF_FILE
        ldx drive
        ldy #LF_FILE
        jsr SETLFS
        jsr OPEN
        bcc :+
        jmp @kerr
:       jsr read_status         ; there? (62: not found)
        bcc @found
        cmp #64                 ; 64, FILE TYPE MISMATCH: USR
        bne :+
        lda try_usr
        beq :++
:       jmp @bad
:       inc try_usr
        jsr CLRCHN
        lda #LF_FILE
        jsr CLOSE
        jmp @open
@found: ldx #LF_FILE
        jsr CHKIN
        bcc :+
        jmp @kerr
:       lda #0
        sta rl
        lda pool_p
        sta lp
        lda pool_p+1
        sta lp+1
@rd:    jsr CHRIN
        jsr add_byte
        bcs @big
        jsr act_step            ; (0.25: the border, each 256 bytes)
        jsr READST
        beq @rd
        and #$BF                ; anything but the end: an error
        beq @f3241
        jmp @kerr
@f3241:
        lda rl                  ; the last line, without a RETURN
        beq :+
        jsr end_line
        bcs @big
:       jsr close_file
        bcc @f3247
        jmp @drv
@f3247:
@cut:   jsr load_ans            ; the answers (NAME.ANS), if there
        lda #0                  ; the first item still open, else the
        jsr head_from           ;  first entry (the top)
        bcc @shown
        sta cur
        tax
@first: cpx n                   ; (or the first with a blank still empty)
        bcs @shown
        jsr kind
        cmp #K_NOTE             ; (notes, run lines: neither)
        bcs @nx
        cmp #K_ITEM
        bne @bl
        ldy #1
        lda (lp),y
        cmp #' '
        beq @open1
        cmp #'-'                ; (doesn't matter: not to do)
        beq @nx
@bl:    jsr find_blank
        bcc @nx
        lda bl_k
        bne @nx
        stx fb_x
        jsr owner               ; its entry's head
        bcs @open1
        ldx fb_x
@nx:    inx
        bne @first
@open1: stx cur
        txa                     ; a few lines above it on the screen
        sec
        sbc #4
        bcs :+
        lda #0
:       sta l_top
@shown: jsr draw_list
        jsr status_back
        jmp ans_msg             ; (answers dropped: said once)
@big:   cmp #0                  ; too many lines: the first ones kept
        bne @wd
        jsr close_file
        jsr cut_list
        jmp @cut
@wd:    pha                     ; a line too long: not a list
        jsr close_file
        lda #0
        sta n
        jsr draw_list
        pla
        tax
        lda big_lo,x
        ldy big_hi,x
        jmp msg_e
@kerr:  jsr read_status
@bad:   jsr CLRCHN
        lda #LF_FILE
        jsr CLOSE
        jsr cmd_close
        lda deflt               ; HOME.CHK not there: RELEASE.CHK
        beq @drv
        dec deflt
        ldy #txt_deflt_len
        ldx #0
        jsr set_deflt
        jmp load_list
@drv:   lda #COL_FRAME          ; (the border after ACTIVITY)
        sta VIC_BORDER
        lda #0
        sta n
        jsr draw_list
        lda #<txt_none
        ldy #>txt_none
        jmp msg_drv

; act_step: each 256th byte read, the border's colour up one when the
; preference "activity on the border" is set (KP_ACT, common/prefs.inc)
act_step:
        inc act_n
        bne @r
        ACTIVITY
@r:     rts

; add_byte: the byte A read into the line being read; carry set: too
; much (A: 0 too many lines, 1 a line too long)
add_byte:
        cmp #$0D
        beq end_line
        cmp #$0A                ; (LF: from a PC, dropped)
        beq @r
        ldy rl
        cpy #LINE_MAX
        bcs @wide
        sta (lp),y
        inc rl
@r:     clc
        rts
@wide:  lda #1
        sec
        rts
; end_line: the line read is a line of the list
end_line:
        ldx n
        cpx #MAXL
        bcs @many
        lda lp
        sta l_lo,x
        lda lp+1
        sta l_hi,x
        lda rl
        sta l_len,x
        jsr ck_line             ; its id: its text's sum, as in the file
        lda ck_lo
        sta l_cl,x
        lda ck_hi
        sta l_ch,x
        inc n
        jsr pool_next
        lda pool_p
        sta lp
        lda pool_p+1
        sta lp+1
        lda #0
        sta rl
        clc
        rts
@many:  lda #0
        sec
        rts

; save_list: the answers written: NAME.ANS (ans_name; the list itself,
; NAME.CHK, is the build's and is not written), scratched, then written
; as a USR file: a line for each line of the list changed ("=IIIIOO TEXT":
; its id, a sum of its text as read, and its place among the list's own
; lines) and each line of the user's own (a note, an item: "+IIIIOO
; TEXT", after the list's line IIIIOO; 000000: at the top). Carry clear:
; saved, else the drive's answer on the status line
save_list:
        jsr put_build           ; the "#BUILD ..." line, current
        bcc :+
        jsr draw_list
:       lda #<txt_saving
        ldy #>txt_saving
        jsr prompt
        jsr ans_name
        lda #'S'                ; "S0:NAME": scratched (62: not there)
        sta cmdbuf
        ldx #1
        jsr name_at
        ldx #<cmdbuf
        ldy #>cmdbuf
        jsr SETNAM
        jsr cmd_open
        bcc :+
        jmp @err
:       jsr read_status
        bcc @open
        cmp #62
        beq @open
        jsr cmd_close
        jmp @err
@open:  lda #1                  ; "0:NAME,U,W"
        sta try_usr
        sta wmode
        lda ftype
        pha
        lda #'U'
        sta ftype
        jsr set_name
        pla
        sta ftype
        lda #LF_FILE
        ldx drive
        ldy #LF_FILE
        jsr SETLFS
        jsr OPEN
        bcc @f3348
        jmp @kerr
@f3348:
        jsr read_status
        bcc @f3350
        jmp @bad
@f3350:
        ldx #LF_FILE
        jsr CHKOUT
        bcc @f3353
        jmp @kerr
@f3353:
        lda #0                  ; the anchor: the top
        sta sv_al
        sta sv_ah
        sta sv_ai
        sta sv_oi
        tax
@wl:    cpx n
        bcc @f3361
        jmp @end
@f3361:
        stx sv_x
        lda l_cl,x
        ora l_ch,x
        bne @orig
        lda #'+'                ; the user's own: after the anchor
        jsr CHROUT
        lda sv_ah
        jsr hex_out
        lda sv_al
        jsr hex_out
        lda sv_ai
        jsr hex_out
        jmp @text
@orig:  jsr ck_line             ; the list's own: changed?
        ldx sv_x
        lda ck_lo
        cmp l_cl,x
        bne :+
        lda ck_hi
        cmp l_ch,x
        beq @anc
:       lda #'='
        jsr CHROUT
        ldx sv_x
        lda l_ch,x
        jsr hex_out
        ldx sv_x
        lda l_cl,x
        jsr hex_out
        lda sv_oi
        jsr hex_out
@text:  lda #' '
        jsr CHROUT
        ldx sv_x
        jsr line
        sta sv_n
        ldy #0
:       cpy sv_n
        bcs :+
        lda (lp),y
        sty sv_y
        jsr CHROUT
        ldy sv_y
        iny
        bne :-
:       lda #$0D
        jsr CHROUT
        ldx sv_x
        lda l_cl,x
        ora l_ch,x
        beq @nx
@anc:   ldx sv_x                ; a line of the list's: the next anchor
        lda l_cl,x
        sta sv_al
        lda l_ch,x
        sta sv_ah
        lda sv_oi
        sta sv_ai
        inc sv_oi
@nx:    ldx sv_x
        inx
        beq @f3423
        jmp @wl
@f3423:
@end:   jsr close_file
        bcs @err
        lda #0
        sta dirty
        jsr draw_name
        lda #<txt_saved
        ldy #>txt_saved
        jsr msg
        clc
        rts
@kerr:  jsr read_status
@bad:   jsr CLRCHN
        lda #LF_FILE
        jsr CLOSE
        jsr cmd_close
@err:   lda #<txt_notsaved
        ldy #>txt_notsaved
        jsr msg_drv
        sec
        rts

; name_cp: nbuf = fname
name_cp:
        ldx flen
        stx nlen
:       lda fname-1,x
        sta nbuf-1,x
        dex
        bne :-
        rts

; take_args: the command line (SHELL.md, Arguments): CHECKLIST ["]NAME["]
; [,T] [/Dn] -> fname, flen (0: none); ,S or ,U the type (ftype, USR
; else); /Dn the drive, adrive (0: none)
take_args:
        lda #0
        sta flen
        sta adrive
        lda #'U'
        sta ftype
        lda BUF                 ; run from BASIC: none
        bpl :+
@x:     rts
:       ldx #0                  ; (0.30) a command line for CHECKLIST only:
        ldy #0                  ;  "CHECKLIST" in the name before COUNT
@cl:    cpx COUNT               ;  ("UZZLE", "T.": a launcher's return,
        bcs @x                  ;  BUF another program's line or the
        lda BUF,x               ;  shell's "//:CHECKLIST.R*", COUNT
        inx                     ;  stale)
        cmp sh_file,y
        beq :+
        ldy #0
        cmp sh_file
        bne @cl
:       iny
        cpy #9
        bcc @cl
        ldy COUNT               ; COUNT at the name's end: a space or $00
        cpy #88
        bcs @x
        lda BUF,y
        beq @x
        cmp #' '
        bne @x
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
@add:   cpx #NAME_MAX
        bcs :+
        sta fname,x
        inx
:       rts

; close_file: the file closed, the drive's answer read; carry set when
; it is an error
close_file:
        lda #COL_FRAME          ; (the border after ACTIVITY)
        sta VIC_BORDER
        jsr CLRCHN
        lda #LF_FILE
        jsr CLOSE
        jsr read_status
        php
        jsr cmd_close
        plp
        rts

; set_name: SETNAM with "0:" (unless the name has a colon: a path), the
; name, and ",U" on the second try (to write: ",T,W", T ftype: wmode)
set_name:
        ldx #0
        jsr name_at
        lda try_usr
        beq :+
        lda #','
        sta cmdbuf,x
        inx
        lda #'U'
        ldy wmode
        beq @t
        lda ftype
@t:     sta cmdbuf,x
        inx
        lda wmode
        beq :+
        lda #','
        sta cmdbuf,x
        inx
        lda #'W'
        sta cmdbuf,x
        inx
:       txa
        ldx #<cmdbuf
        ldy #>cmdbuf
        jmp SETNAM

; name_at: "0:" and the name (nbuf, nlen) into cmdbuf from X (with a
; colon in the name, a path: the name alone); A, X = the length
name_at:
        ldy #0
:       cpy nlen
        beq :+
        lda nbuf,y
        iny
        cmp #':'
        bne :-
        ldy #0                  ; (a colon: as it is)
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
        and #$80                ; no drive
        bne nodev
        jsr READST
        ldy st_y
        and #$40                ; the end of the line
        beq @rd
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

        .segment "CODE"
; ---------------------------------------------------------------------------
; Text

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

; put_dec: A (0-255) in decimal, no leading zeros
put_dec:
        ldx #0                  ; X: digits put
        ldy #100
        jsr @dig
        ldy #10
        jsr @dig
        ora #fbyte('0')
        jmp putc
@dig:   sty pd_d
        ldy #0
:       cmp pd_d
        bcc :+
        sbc pd_d
        iny
        bne :-
:       pha
        tya
        bne :+
        cpx #0
        beq @none
:       ora #fbyte('0')
        jsr putc
        inx
@none:  pla
        rts

; scr_rev: ASCII (PETSCII, the upper case set) to its code in the font
scr_rev:
        cmp #$40
        bcc :+
        and #$3F
:       ora #$80
        rts

; ---------------------------------------------------------------------------
; Texts (fcode: the font's codes; 0 at the end)

        .segment "RODATA"
keys:   .byte KEY_DOWN, KEY_UP, KEY_HOME, KEY_F1, KEY_F7
        .byte ' ', KEY_RETURN, KEY_SRETURN, 'N'
        .byte 'S', KEY_CBM_S, 'Q', KEY_STOP, KEY_CBM_Q, KEY_CLOSE
        .byte KEY_F3, KEY_CBM_O, 'E', 'R', '?', '-', 'A', KEY_DEL
        .byte KEY_LARR, '/'     ; (/: as in 0.18)
        .byte KEY_CBM_F
NKEYS = * - keys

txt_title:   fcode "CHECKLIST  V", CHECKLIST_VERSION, " "
TK_COL = 2 + .strlen("CHECKLIST  V") + .strlen(CHECKLIST_VERSION) + 1
TK_W   = 8                      ; "250/250 "
             .byte 0
ch_t_title:  .byte "CHECKLIST  V", CHECKLIST_VERSION, " OPEN A LIST", 0
bar:         .byte " ~", KEY_F3, "OPEN  {SSAVE  ~ES{EEND  {QQUIT", 0
txt_reading: fcode "READING"
             .byte 0
txt_find:    fcode "FIND: "
             .byte 0
txt_nf:      fcode "NOT FOUND"
             .byte 0
txt_saving:  fcode "SAVING"
             .byte 0
txt_saved:   fcode "SAVED"
             .byte 0
txt_notsaved: fcode "NOT SAVED: "
             .byte 0
txt_none:    fcode "NO LIST: "
             .byte 0
txt_cut:     fcode "TOO LONG: ONLY THE FIRST "
             .byte 0
txt_cut2:    fcode " LINES"
             .byte 0
txt_wide:    fcode "NOT A LIST: A LINE OVER 40"
             .byte 0
big_lo:      .byte 0, <txt_wide
big_hi:      .byte 0, >txt_wide
txt_empty:   fcode "NOTHING TO SAVE"
             .byte 0
txt_sending: fcode "SENDING TO THE ULTIMATE"
             .byte 0
txt_sent:    fcode "SENT: "
             .byte 0
txt_notsent: fcode "NOT SENT: "
             .byte 0
txt_noult:   fcode "NO ULTIMATE: SAVE AND COPY THE DISK"
             .byte 0
txt_w_dir:   fcode "FOLDER "
             .byte 0
txt_w_full:  fcode "NO NEW FILE "
             .byte 0
txt_w_write: fcode "WRITING "
             .byte 0
us_why_lo:   .byte 0, <txt_w_dir, <txt_w_full, <txt_w_write
us_why_hi:   .byte 0, >txt_w_dir, >txt_w_full, >txt_w_write
txt_long:    fcode "NAME TOO LONG"
             .byte 0
txt_noroom:  fcode "NO ROOM FOR MORE LINES"
             .byte 0
txt_ans:     fcode "ANSWER: RETURN ENDS, STOP CANCELS"
             .byte 0
txt_note:    fcode "NOTE: RETURN ENDS, STOP CANCELS"
             .byte 0
txt_newi:    fcode "NEW ITEM: RETURN ENDS, STOP CANCELS"
             .byte 0
txt_delq:    fcode "DELETE YOUR ITEM? Y/N"
             .byte 0
txt_nodel:   fcode "ONLY YOUR OWN ITEMS (+) CAN GO"
             .byte 0
txt_drop:    fcode "OLD ANSWERS DROPPED: "
             .byte 0
txt_newp:    .byte "[ ] + "            ; a new item's start (the user's own)
txt_ansx:    .byte "ANS"
md_p:        .byte 1, 10, 100
txt_norun:   fcode "NOTHING TO RUN HERE"
             .byte 0
bd_dir:      .byte "$:Q#Q"          ; (no file has this name)
bd_head:     .byte "#", $C2, $D5, $C9, $CC, $C4, " "   ; #BUILD (PETSCII)
bd_ver:      .byte " ", $D6, CHECKLIST_VERSION, 0      ; " V0.04"
txt_runp:    .byte "RUNNING ", 0    ; (PETSCII, on BASIC's screen)
txt_notld:   fcode "NOT LOADED: "
             .byte 0
txt_ended:   fcode "IT ENDED WITH AN ERROR: "
             .byte 0
txt_lost:    fcode "BACK; THE LIST'S NAME WAS LOST"
             .byte 0
txt_nodrive: .byte "NO DRIVE"
txt_nodrive_len = * - txt_nodrive
txt_deflt:   .byte "RELEASE.CHK"
txt_deflt_len = * - txt_deflt
txt_home:    .byte "HOME.CHK"
txt_home_len = * - txt_home
txt_notep:   .byte "    > "            ; a note's start

NSTATES = 7
st_chr:  .byte ' ', PET_x, PET_LARR, '!', '?', '*', '-'   ; the states in the file
st_f:    fcode " x"                              ;  on the screen
         .byte CH_LARR
         fcode "!?*-"
st_col:  .byte COL_PAPER, COL_X, COL_MORE, COL_BAD, COL_UNS, COL_HUH, COL_NVM
sm_ord:  .byte 1, 2, 3, 4, 5, 6, 0              ; the counts' order

; the pop-up menus (popup.inc): N, W, then N strings in the font's codes
MN_W = 20
.macro mn_states
        fcode "[ ] OPEN"
        .byte 0
        fcode "[x] WORKS"
        .byte 0
        fcode "["
        .byte CH_LARR
        fcode "] NEEDS MORE WORK"
        .byte 0
        fcode "[!] BROKEN"
        .byte 0
        fcode "[?] NOT SURE"
        .byte 0
        fcode "[*] SAY WHAT?"
        .byte 0
        fcode "[-] NEVER MIND"
        .byte 0
        fcode "NOTE"
        .byte 0
        fcode "NEW ITEM"
        .byte 0
        fcode "SEND"
        .byte 0
.endmacro
mn_st:  .byte 10, MN_W
        mn_states
mn_ans: .byte 11, MN_W           ; (an entry with a blank)
        mn_states
        fcode "ANSWER"
        .byte 0
mn_run: .byte 11, MN_W           ; (with a program to run)
        mn_states
        fcode "RUN"
        .byte 0
mn_ar:  .byte 12, MN_W           ; (both)
        mn_states
        fcode "ANSWER"
        .byte 0
        fcode "RUN"
        .byte 0
mn_lo:  .byte <mn_st, <mn_ans, <mn_run, <mn_ar
mn_hi:  .byte >mn_st, >mn_ans, >mn_run, >mn_ar

row_lo: .repeat 25, i
        .byte <(SCREEN + i*40)
        .endrep
row_hi: .repeat 25, i
        .byte >(SCREEN + i*40)
        .endrep

        .segment "CODE"
PORTS_JOY = 1                   ; joy_keys: fire is RETURN
PORTS_IRQ = 1                   ; the pointer moved by the IRQ (mouse_frame)
PORTS_IRQ_HI = 2                ;  (its code in HICODE: CODE is full)
PORTS_SHAPE_HI = 1              ;  (pointer_shape in HICODE too, 0.79)
PORTS_BUSY = 1                  ; the busy cloud while the chooser reads
PORTS_WHEEL = 1                 ; the wheel (wheel_poll, wheel_top; the
                                ;  user, 0.26: "MOUSEWHEEL SCROLL DESIRED")
PORTS_WHEEL_HI = 1              ;  (in HICODE, the IRQ's part in HICODE2:
PORTS_WHEEL_HI2 = 1             ;  CODE is full)
        .include "ports.inc"
PU_REDRAW = draw_screen          ; (its menus are up to 12 x 21 cells: more
                                ;  than popup.inc's buffer; nothing saved)
        .include "popup.inc"
        .include "checkfind.inc" ; where an entry's program is
; the file chooser (common/chooser.inc), in our skin (chars14_mac,
; GLYPHS_FONT 0: no font switch), past the font
        .segment "HICODE"
        .include "clip.inc"     ; the clipboard (C= V in the line editor)
LE_FIXED = 1                    ; (a fixed start, the rest of the line)
LE_CLIP = 1
        .include "lineed.inc"   ; typing a line (answers, notes)
CH_KEEP = 1                     ; (0.85) opened again where it was
CH_STAY = 1                     ; the drive left in the list's directory:
        .include "chooser.inc"  ;  SAVE writes it back there
; the feedback line (common/feedback.inc)
.ifdef FEEDBACK
.define FB_ID "CHECKLIST V", CHECKLIST_VERSION
        .pushseg
        .segment "HICODE"
        .include "feedback.inc"
        .popseg
.endif
; SEND: a file into the Ultimate's file system (the library built in)
uci_ptr = cp
        .include "usave.inc"

; ---------------------------------------------------------------------------
; The font: chars14_mac at $2000 (checklist.cfg), where the VIC-II sees RAM
        .segment "FONT"
font:   .incbin "chars14_mac.bin", 0, CH_LARR*8
        .byte $FF, $EF, $CF, $80, $80, $CF, $EF, $FF   ; the back arrow:
        .incbin "chars14_mac.bin", CH_LARR*8+8, CH_RUNS*8-CH_LARR*8-8   ; the ROM's, reversed
        .byte $FF, $BF, $9F, $8F, $87, $8F, $9F, $BF   ; the run sign: a
        .incbin "chars14_mac.bin", CH_LARR*8, 8        ; triangle; the "_"
        .incbin "chars14_mac.bin", CH_BLANK*8+8, $7C0-CH_BLANK*8-8
        .assert CH_BLANK = CH_RUNS+1, error, "the font's pieces in order"
        .assert font = $2000, error, "the font must be at $2000"
FONT_MEM = <($10 | ((font >> 10) & $0E))   ; $D018: the screen, the font
        .segment "CODE"

        .segment "BSS"
drive:     .res 1
adrive:    .res 1               ; the drive from /Dn (0: none)
act_n:     .res 1               ; (the list read: its bytes, for ACTIVITY)
ftype:     .res 1               ; the file's type when written: U or S
nest:      .res 1               ; $80: this list was opened from HOME.CHK
deflt:     .res 1               ; HOME.CHK tried for want of a name
ta_d:      .res 1               ; (take_args)
ta_t:      .res 1
frame:     .res 1               ; frames (the IRQ counts)
fname:     .res NAME_MAX        ; the list's name
flen:      .res 1
nbuf:      .res NAME_MAX        ; (the name for the drive)
nlen:      .res 1
cmdbuf:    .res NAME_MAX+8
try_usr:   .res 1
wmode:     .res 1               ; 1: set_name for writing
stbuf:     .res 40
stlen:     .res 1
st_y:      .res 1
; the list
n:         .res 1               ; its lines
l_lo:      .res MAXL            ; each line's slot
l_hi:      .res MAXL
l_len:     .res MAXL            ;  and length
pool_p:    .res 2               ; the next slot
rl:        .res 1               ; (load_list: the line being read)
dirty:     .res 1               ; 1: changed since read or saved
cur:       .res 1               ; the cursor's entry ($FF: none)
sel_e:     .res 1               ;  the line after it
l_top:     .res 1               ; the first line on the screen
follow:    .res 1               ; 1: the list follows the cursor
redraw:    .res 1               ; 1: the scroll bar moved the list
kl:        .res 1               ; (line: the length)
bl_s:      .res 1               ; (find_blank)
bl_e:      .res 1
bl_k:      .res 1
ee_h:      .res 1               ; (entry_end, note_of, blank_of)
ee_e:      .res 1
c_st:      .res NSTATES               ; the items in each state
cn_x:      .res 1
ck_l:      .res 1               ; (click: the line)
mw_y:      .res 1
ins_at:    .res 1               ; (insert_line)
; typing
editing:   .res 1               ; 1: ed_line is being typed
ed_line:   .res 1
ed_new:    .res 1               ; 1: the note's line is new
ed_pkey:   .res 1               ; a key that left a field (0: none)
ed_pclk:   .res 1               ; 1: a click left it (mc_row, mc_col)
tk_n:      .res 1               ; the items ticked (draw_tick)
ed_a:      .res 1               ; the part typed: from
ed_e:      .res 1               ;  to (lineed.inc: le_len)
ed_len:    .res 1
ed_txt:    .res LINE_MAX+2
bd_name:   .res 16              ; the disk's name (the build)
bd_len:    .res 1
bd_i:      .res 1
bd_tl:     .res 1
fb_x:      .res 1               ; (load_list)               ; (put_build: the line, its length)
bd_txt:    .res 40
mydrv:     .res 1               ; the drive CHECKLIST came from
back:      .res 1               ; 1 back from a program, 2 (its list lost)
bk_err:    .res 1               ;  how it ended (k_err)
sv_fail:   .res 1               ; 1: the last save before going failed
ee_k:      .res 1               ; (note_of, run_of: the kind)
dr_nc:     .res 1               ; (draw_row: a note's or a run line's colour)
mn_a:      .res 1               ; (menu_which: 1 the menu has ANSWER)
ru_l:      .res 1               ; (k_run: the line, the name's length)
ru_n:      .res 1
ub_l:      .res 1               ; (us_byte: the line, the place in it)
ub_p:      .res 1
mt_i:      .res 1               ; (mt_put)
mt_y:      .res 1
sv_x:      .res 1               ; (save_list)
sv_y:      .res 1
sv_n:      .res 1
sv_al:     .res 1               ; (save_list: the anchor's id and place,
sv_ah:     .res 1               ;  the place of the list's lines)
sv_ai:     .res 1
sv_oi:     .res 1
l_cl:      .res MAXL            ; each line's id (0: the user's own)
l_ch:      .res MAXL
ck_lo:     .res 1               ; (ck_line)
ck_hi:     .res 1
ans_drop:  .res 1
lcut:      .res 1               ; a list cut: the lines kept (0: all)               ; answers whose line is gone
RB_MAX = 48
rb:        .res RB_MAX          ; (load_ans: a line read)
rb_n:      .res 1
r_cl:      .res 1               ;  its id and place
r_ch:      .res 1
r_oi:      .res 1
hx_v:      .res 1
hx_bad:    .res 1
ed_pl:     .res 1               ; (note_ed: the prompt)
ed_wrap:   .res 1               ; (note_edit: 1 a note, it wraps;
ed_ch:     .res 1               ;  the character that wrapped it;
ed_cut:    .res 1               ;  where the line was cut)
ed_ph:     .res 1
ed_cur:    .res 1               ;  the cursor before
dl_n:      .res 1               ; (k_del)
md_v:      .res 1               ; (mt_dec)
md_f:      .res 1
; the screen
cx:        .res 1               ; (putc: the column from dp)
pcol:      .res 1               ;  the colour
pc_y:      .res 1
ps_y:      .res 1
pd_d:      .res 1
dl_i:      .res 1               ; (draw_list, draw_row)
dr_r:      .res 1
dr_sr:     .res 1
dr_l:      .res 1
dr_c:      .res 1
dr_k:      .res 1
dr_n:      .res 1
dr_g:      .res 1
dr_ed:     .res 1
ir_c:      .res 1
sm_i:      .res 1               ; (draw_summary)
sm_s:      .res 1
li:        .res 1
bi:        .res 1               ; (draw_bar)
bcol:      .res 1
key:       .res 1
kcol:      .res 1
bar_key:   .res 40              ; the buttons' keys by column
mb_prev:   .res 1               ; the mouse's buttons last frame
mc_btn:    .res 1               ;  the one pressed
msg_col:   .res 1               ; the message
msg_t:     .res 1               ;  its frames left (0: the counts)
msg_txt:   .res 40
fd_txt:    .res FD_MAX          ; find: the text (kept for the next)
fd_len:    .res 1
fd_from:   .res 1               ;  the entry it started on
fd_nf:     .res 1               ;  1: not found
fm_l:      .res 1               ; (fd_go, fd_match)
fm_n:      .res 1
fm_x:      .res 1
fm_i:      .res 1
fm_last:   .res 1
fm_c:      .res 1
sb_max:    .res 1               ; the scroll bar
sb_size:   .res 1
sb_room:   .res 1
sb_pos:    .res 1
sb_m:      .res 1               ;  held: 1-4 a step, 5 the thumb dragged
sb_r:      .res 1
sb_grab:   .res 1
sb_tt:     .res 1
dv:        .res 2
dvd2:      .res 1
pc_t:      .res 1               ; (ports.inc)
pc_w:      .res 1
        .segment "CODE"
        .assert __BSS_RUN__ + __BSS_SIZE__ <= POOL, lderror, "the variables run into POOL" ; (cleared by the page: into POOL too, empty at the start)
