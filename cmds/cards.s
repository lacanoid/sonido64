; ===========================================================================
; cards - plays stacks of cards: the lessons (docs/CARDS.md, docs/LESSONS.md)
;
;   CARDS ["]NAME["] [/Dn]   the stack NAME (.CRD added when it has no dot)
;   CARDS                    HOME.CRD, else the lessons' page (cardscore.inc)
;
; A stack is a file made by tools/stack.py from a text (lessons/*.txt):
; cards, each with a background, texts, buttons, a piano, a note's readout,
; and small scripts. It is loaded whole at STK. A script runs from the main
; loop, a few actions a frame (script_step); the phrases it plays run in
; the frame IRQ (sq_frame) on the instrument engine (common/instr.inc).
;
; Keys: CRSR left/right (or < and >) the card before, after; HOME the stack
;   HOME.CRD (there: its first card), SHIFT + HOME the first card; CRSR
; up/down choose a button, RETURN presses it (no button: the next card);
; SPACE the phrase again; F3 the map; F5 the lessons; C= + O the chooser; RUN/STOP,
; C= + Q, the close box: quit. On a card with a piano the letters and
; digits play it (as KLANG's), but for a digit that is a button's key.
; ===========================================================================

        .macpack longbranch     ; (jeq, jne ...: a branch, or its jump)
        .include "sys.inc"
        .import __BSS_RUN__, __BSS_SIZE__
        .include "proginfo.inc"
ULT_XDOS = 1                    ; (xdos64's stub: app.inc's TV off)
        .include "ultapi.inc"
THEME_MODES = 3                 ; light and dark (theme.inc)
        .include "theme.inc"
GLYPHS_FONT = 0                 ; chars14_mac (docs/FONT.md)
        .include "font.inc"

.define CARDS_VERSION "0.03"

SCREEN  = $0400
COLRAM  = $D800
VIC        = $D000
VIC_CTRL1  = $D011              ; bit 7: the raster's bit 8
VIC_RASTER = $D012
VIC_MEMSETUP = $D018
VIC_IRR    = $D019
VIC_IMR    = $D01A
VIC_BORDER = $D020
VIC_BG0    = $D021
VIC_SPR0COL = $D027
CIA1_PRA   = $DC00              ; (ports.inc: CIA1_PRB)
CIA1_ICR   = $DC0D
SPR_DATA   = $27C0              ; the pointer's sprite (ports.inc)
SPR_BLACK  = $2800              ; the light on a black key,
SPR_WHITE  = $2840              ;  on a white one
CH_BLOCK   = $A0                ; a paper cell
IRQ_LINE   = 251                ; below the text (PAL and NTSC)

STK      = $7900                ; the stack, 9.75 KB at most (tools/stack.py:
STK_END  = $A000                ;  ROOM); its file says STK_LD, its places
STK_LD   = $7000                ;  count from its start
; its header (tools/stack.py, build)
H_VER    = 3                    ; after "CRD": the version
H_SIZE   = 4
H_CARDS  = 6                    ; how many cards, backgrounds, phrases,
H_BACKS  = 7                    ;  instruments, wave rows, questions
H_PHR    = 8
H_INS    = 9
H_WAVE   = 10
H_QUEST  = 11
H_TCARD  = 12                   ; where (from STK) their tables are
H_TBACK  = 14
H_TPHR   = 16
H_TINS   = 18
H_TWAVE  = 20
H_TITLE  = 22
H_LEN    = 32
STK_VER  = 1
; a card, a background
C_BACK   = 0                    ; 1 + its background (0: none)
C_FLAGS  = 1                    ; bit 0: a question
C_OPEN   = 2                    ; its scripts (0: the background's)
C_RIGHT  = 4
C_WRONG  = 6
C_TITLE  = 8                    ; its title, 0, its items, 0
; an item: its type, its length, its group's bit (bit 0: always shown)
T_TEXT   = 1
T_BUTTON = 2
T_PIANO  = 3
T_NOTE   = 4
T_CHORD  = 5
T_SHAPE  = 6
T_STAFF  = 7
RC_MAX   = 8                    ; RECORD: notes at most
RC_END   = 75                   ;  frames without one: done
SH_MAX   = 16                   ; SHAPE: notes across, rows
SH_ROWS  = 8
; a phrase
P_TAG    = 0
P_LAST   = 2                    ; its last note
P_TRACKS = 3
P_INC    = 4                    ; ticks a frame, 8.8: PAL, then NTSC
P_TRK    = 8                    ; its tracks, from STK
NTRK     = 4

MAX_CARDS = 42
MAX_BTN  = 14
NFLAG    = 8                    ; the flags: NAMES, KEYS, LIGHTS, SNAP, STEPS,
                                ;  INTERVAL, ARP
FL_NAMES = 0
FL_KEYS  = 1
FL_LIGHTS = 2
FL_SNAP  = 3                    ; only the SCALE's notes from the piano
FL_STEPS = 4                    ; its steps, 1-7, as the keys' names
FL_IVAL  = 5                    ; NOTE: the interval's name, not its ratio
FL_B     = 7                    ; AB: the second version sounds
FL_ARP   = 6                    ; the keys held played one after another
ARP_SOFT = 6                    ;  faster than so many frames: no new attack
; ct_st: a card's state
CS_SEEN  = $80
CS_FIRST = $01                  ; right the first time
CS_WRONG = $02                  ; wrong before it was right
CS_RIGHT = $04

KEY_RETURN = $0D
KEY_STOP  = $03
KEY_DOWN  = $11
KEY_UP    = $91
KEY_RIGHT = $1D
KEY_LEFT  = $9D
KEY_HOME  = $13
KEY_CLR   = $93                 ; SHIFT + HOME
KEY_F3    = $86
KEY_F5    = $87
KEY_CBM_Q = $AB                 ; C= + Q, as GETIN gives it
KEY_CBM_O = $B9                 ; C= + O
KEY_CLOSE = $FF                 ; (the close box clicked)

HEAD_ROW = 1                    ; the card's title
C_ROW    = 2                    ; the card: rows 2-22
C_ROWS   = 21
BAR_ROW  = 23                   ; the shell's buttons
STA_ROW  = 24

PK_LOW   = 48                   ; the piano: C-3 to E-5
PK_N     = 29
NPK      = 34                   ; its keys on the C64's keyboard
P_COL    = 3                    ; the first white key's column
KM_CBM   = 61                   ; C= in the matrix (held: no notes)
KM_SPACE = 60                   ; SPACE (TAP)
TAP_MAX  = 8                    ; TAP: the times between taps at most
TAP_NOTE = 72                   ;  a tap's note, C-5
TAP_WAIT = 150                  ;  frames without a tap: from the start
G_BLK_L  = $E0                  ; the piano's pieces (FONT): the left half
G_BLK_R  = $E1                  ;  black, the right half black,
G_LINE   = $E2                  ;  white with the line at its right,
G_END_L  = $E3                  ;  white, the key's end,
G_END_R  = $E4                  ;  the same with the line,
G_WHITE  = $E5                  ;  white
.if THEME_IS_DARK
COL_TEACH = 14                  ; the light on a key: the lesson's note
COL_USER = 5                    ;  the user's
.else
COL_TEACH = 14
COL_USER = 5
.endif

LF_FILE  = 2                    ; logical file and secondary address
LF_CMD   = 15
NAME_MAX = 16

        .segment "ZEROPAGE"     ; $22-$29: lent to the chooser while it runs
ch_p:   .res 2
ch_q:   .res 2
ch_t:   .res 2
ch_c:   .res 2
cp = ch_p                       ; a text, a table
dp = ch_q                       ; the screen
ep = ch_t                       ;  and its colour RAM
scp = ch_c                      ; the script's next action
lp = ch_p                       ; (instr.inc, lib_sec: not called here)

        .segment "ZPX": zeropage ; $57-$5C
sidp:   .res 2                  ; the engine's (instr.inc), sidfind.inc's
sid_at_z = sidp
sqp:    .res 2                  ; (the IRQ: a track's next byte)
ip:     .res 2                  ; an item

        .segment "ZPFREE": zeropage ; $FB-$FE: the engine's (instr.inc)
zt:     .res 2
wp:     .res 2
rp = wp
sid_of_z = zt

        .segment "LOADADDR"
        .word $0801

        .include "cards.r64.inc"        ; (its resource lines: CARDS.R64)
        .segment "EXEHDR"               ; 10 SYS ..., then the letters
        prog_info "+PNCEIDAGKJH #TEI"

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
        jsr sv_init
        jsr sys_init            ; (app.inc: the machine kept, given back
                                ;  by sys_quit)
        jsr take_args           ; (BUF first: nothing else has used it)
        lda FA                  ; the drive we came from, 8 if lower
        cmp #8
        bcs :+
        lda #8
:       ldx adrive              ; /Dn given: that one
        beq :+
        txa
:       sta drive
        lda #$80                ; SHIFT + C= does not switch the font
        sta MODE
        lda #0
        sta NDX
        sta VIC_SPREN
        sta VIC+$17             ; (the sprites: no stretch, in front, one
        sta VIC+$1B             ;  colour)
        sta VIC+$1C
        sta VIC+$1D
        lda #FONT_MEM           ; the screen at $0400, the font (chars14_mac)
        sta VIC_MEMSETUP
        lda #COL_INK            ; the ink (the font: a set bit is paper)
        sta VIC_BG0
        lda #1                  ; the keys' letters shown, and their names
        sta fl+FL_KEYS
        sta fl+FL_NAMES
        ldx #NPK-1              ; no key held
        lda #$FF
:       sta pk_note,x
        dex
        bpl :-
        sta mnote
        jsr detect_system
        lda app_caps            ; the SIDs (sidfind.inc)
        and #CM_C128
        jsr sid_find
        lda #0
        tay
        ldx nsid
        dex
        beq :+
        lda sid_lo+1
        ldy sid_hi+1
:       jsr voices_setup        ; 3 voices, or 6 on two SIDs (play)
        lda #$0F
        jsr sids_clear
        jsr voices_reset
        jsr irq_on
        lda frame               ; a frame later: the POT values settled
:       cmp frame
        beq :-
        sta seed
        jsr mouse_init
        jsr draw_screen
        lda flen                ; a name given: that stack
        bne @open
        jsr ls_start            ; none: HOME.CRD, or the lessons' page
        jmp loop
@open:  jsr add_crd
        jsr stk_open

; the main loop, once a frame
loop:   lda frame
:       cmp frame
        beq :-
        jsr mouse_get
        jsr joy_keys
        jsr pointer
        jsr kscan               ; the keyboard matrix,
        jsr piano               ;  the notes from it
        jsr arp_step
        jsr lights
        jsr note_show
        jsr chord_show
        jsr shape_show
        jsr staff_step
        jsr rc_step
        jsr mo_step
        jsr script_step
        jsr tap_step
        jsr sv_tick
        jsr click               ; a click: done, or its key
        bcs @key
        jsr GETIN
.ifdef FEEDBACK
        jsr fb_key              ; C= + B, a click on the @: feedback
.endif
        beq loop
@key:   jsr do_key
        jmp loop

; do_key: the key A: the map's, else a button's, else the shell's
do_key: cmp #'>'                ; > and <, as the bar shows them, too
        bne :+
        lda #KEY_RIGHT
:       cmp #'<'
        bne :+
        lda #KEY_LEFT
:       ldx map_on
        beq :+
        jmp map_key
:       ldx tp_on               ; a rhythm to tap: SPACE is a tap (tap_step),
        beq :+                  ;  RETURN and fire too, no button chosen
        cmp #' '
        beq @none
        cmp #KEY_RETURN
        bne :+
        ldx foc
        bne :+
        jmp tap_hit
@none:  rts
:       ldx bt_n
        beq @sh
:       dex
        cmp bt_code,x
        bne :+
        jmp press
:       cpx #0
        bne :--
@sh:    ldx #NKEYS-1
:       cmp keys,x
        beq @do
        dex
        bpl :-
        rts                     ; not ours (the piano's): nothing
@do:    txa
        asl a
        tax
        lda key_acts+1,x
        pha
        lda key_acts,x
        pha
        rts
keys:   .byte KEY_RIGHT, KEY_LEFT, KEY_HOME, KEY_CLR, KEY_DOWN, KEY_UP, KEY_RETURN
        .byte ' ', KEY_F3, KEY_F5, KEY_CBM_O, KEY_STOP, KEY_CBM_Q, KEY_CLOSE
NKEYS = * - keys
key_acts:
        .word k_next-1, k_back-1, k_home-1, k_first-1, k_down-1, k_up-1, k_return-1
        .word k_again-1, k_map-1, k_list-1, k_open-1, quit-1, quit-1, quit-1
        .assert * - key_acts = 2*NKEYS, error, "key_acts: a word a key"

; quit: the machine as it was; back to BASIC (and the shell)
quit:   jmp sys_quit
quit_hook:                      ; (sys_back) every SID silent
        lda #0
        jmp sids_clear

; ---------------------------------------------------------------------------
; Cards

k_next: ldx cur                 ; the card after, before (none: nothing)
        inx
        cpx STK+H_CARDS
        bcs k_no
        txa
        jmp go_card
k_back: ldx cur
        beq k_no
        dex
        txa
        jmp go_card
k_first:
        lda #0
        beq go_card
k_no:   rts

; go_card: the card A opened: silence, its own state new, drawn, ON OPEN
go_card:
        ldx have                ; (none: nothing)
        beq k_no
        jsr sv_go               ; (a new run, the time)
        sta cur
        jsr sq_stop
        ldx #PK_N-1             ; no key marked
        lda #0
:       sta marks,x
        dex
        bpl :-
        sta sc_on
        sta want_on
        sta st_rd
        sta tp_on
        sta rc_st
        sta sh_n
        sta hold_on
        sta cs_low
        sta trans
        sta fl+FL_SNAP
        sta fl+FL_STEPS
        sta pn_und              ; (nothing below the piano yet)
        sta fl+FL_IVAL
        sta fl+FL_ARP
        sta fl+FL_B
        ldx #11                 ; no scale
:       sta deg,x
        dex
        bpl :-
        sta foc
        sta nr_n
        lda #1
        sta shown               ; (only what is always shown)
        sta arp_sp+1            ; (at the next key at once)
        ldx #8
        stx arp_sp
        sta fl+FL_LIGHTS
        lda #$FF
        sta ask_ph
        sta last_ph
        ldx cur
        lda ct_st,x
        ora #CS_SEEN
        sta ct_st,x
        jsr msg_none
        jsr draw_card
        jsr sv_end              ; (the last: the score)
        ldy #C_OPEN
; run_on: the card's script at Y (C_OPEN ...), else its background's
run_on: sty ro_y
        ldx cur
        jsr card_at
        jsr @try
        bcs @r
        ldx bk
        beq @r
        dex
        jsr back_at
@try:   ldy ro_y                ; carry set: there is one, started
        lda (cp),y
        pha
        iny
        lda (cp),y
        tay
        pla
        bne :+
        cpy #0
        clc
        beq @r
:       jsr run
        sec
@r:     rts

; run: the script at A/Y (from STK) from the next frame on
run:    sta scp
        tya
        clc
        adc #>STK
        sta scp+1
        lda #1
        sta sc_on
        lda #0
        sta sc_wt
        rts

; card_at, back_at: cp = the card, the background X (Y kept)
card_at:
        lda STK+H_TCARD
        sta cp
        lda STK+H_TCARD+1
        jmp tab_at
back_at:
        lda STK+H_TBACK
        sta cp
        lda STK+H_TBACK+1
; tab_at: the table at cp/A (from STK): cp = its entry X's place
tab_at: clc
        adc #>STK
        sta cp+1
        sty ta_y
        txa
        asl a
        tay
        lda (cp),y
        pha
        iny
        lda (cp),y
        clc
        adc #>STK
        sta cp+1
        pla
        sta cp
        ldy ta_y
        rts

; ---------------------------------------------------------------------------
; Buttons

; k_down, k_up: the next, the previous button chosen; k_return: pressed
; (none chosen yet: the first chosen; no buttons: the next card)
k_down: jsr foc_x
        bmi :+                  ; (none: the first)
        inx
        cpx bt_n
        bcc foc_set
:       ldx #0
        beq foc_set
k_up:   jsr foc_x
        dex
        bpl foc_set
        ldx bt_n
        dex
foc_set:
        lda bt_n
        beq :+
        lda bt_code,x
        sta foc
        jmp draw_btns
:       rts
k_return:
        lda bt_n
        bne :+
        jmp k_next
:       jsr foc_x
        bmi k_down
; press: the button X: its script
press:  lda bt_lo,x
        sta cp
        lda bt_hi,x
        sta cp+1
        ldy #7                  ; (its script's place)
        lda (cp),y
        pha
        iny
        lda (cp),y
        tay
        pla
        jmp run

; foc_x: X = the button chosen; N set: none
foc_x:  ldx bt_n
        lda foc
        beq @no
:       dex
        bmi @r
        cmp bt_code,x
        bne :-
        cpx #0
@r:     rts
@no:    ldx #$FF
        rts

; ---------------------------------------------------------------------------
; Scripts (tools/stack.py, OPS; docs/CARDS.md)

SC_MAX = 16                     ; actions a frame at most

script_step:
        lda sc_on
        beq @r
        lda sc_wt               ; WAIT: tenths of a second, or the phrase
        beq @go
        bmi @ph
        dec sc_fr
        bne @r
        jsr tenth
        dec sc_wt
        bne @r
        beq @go
@ph:    lda sq_on
        ora mo_on
        bne @r
        sta sc_wt
@go:    lda #SC_MAX
        sta sc_n
@n:     ldy #0
        lda (scp),y
        beq @end
        cmp #NOPS
        bcs @end                ; (a newer stack's action: the end)
        jsr sc_next
        asl a
        tax
        lda ops+1,x
        sta sc_jmp+1
        lda ops,x
        sta sc_jmp
        jsr @do
        lda sc_on
        beq @r
        lda sc_wt
        bne @r
        dec sc_n
        bne @n
@r:     rts
@do:    jmp (sc_jmp)
@end:   lda #0
        sta sc_on
        rts

ops:    .word 0, op_play, sq_stop, op_wait, op_go, op_show, op_hide, op_say
        .word op_mark, op_key, op_ask, again, op_answer, op_want
        .word is_right, is_wrong, op_set, op_tap
        .word op_scale, op_hold, op_speed
        .word op_record, op_mine, op_echo, op_ab, op_open, op_list
        .word op_read, op_any
NOPS = (* - ops) / 2

; sc_byte: A = the script's next byte; sc_next: past it (A kept)
sc_byte:
        ldy #0
        lda (scp),y
sc_next:
        inc scp
        bne :+
        inc scp+1
:       rts

tenth:  ldx #5                  ; the frames of a tenth of a second
        lda ntsc
        beq :+
        inx
:       stx sc_fr
        rts

op_play:
        jsr sc_byte
        jmp sq_play
op_wait:
        jsr sc_byte
        tax
        bne :+
        ldx #$80                ; (the phrase's end)
:       stx sc_wt
        jmp tenth
op_go:  jsr sc_byte
        ldx #0
        stx sc_on
        cmp #$FF
        beq @nx
        cmp #$FE
        beq @bk
        jmp go_card
@nx:    jmp k_next
@bk:    jmp k_back
op_show:
        jsr sc_byte
        ora shown
        sta shown
        jmp draw_items
op_hide:
        jsr sc_byte
        eor #$FF
        and shown
        sta shown
        jmp draw_card
op_say: lda scp
        ldy scp+1
        jsr msg
:       jsr sc_byte
        cmp #0
        bne :-
        rts
op_mark:
        ldx #PK_N-1
        lda #0
:       sta marks,x
        dex
        bpl :-
        jsr sc_byte
        sta sc_c
:       lda sc_c
        beq :+
        dec sc_c
        jsr sc_byte
        tax
        lda #1
        sta marks-PK_LOW,x
        bne :-
:       jmp pn_labels
        .segment "HICODE"
; SCALE: its first note (0-11), its notes from there, a bit each (0-7,
; then 8-11): their steps in deg, by the note; its keys marked
op_scale:
        jsr sc_byte
        sta sc_c
        jsr sc_byte
        sta sc_m
        jsr sc_byte
        sta sc_m+1
        lda #0
        sta pn_c                ; (the steps counted)
        ldy #12
@d:     ldx sc_c
        lsr sc_m+1
        ror sc_m
        lda #0
        bcc :+
        inc pn_c
        lda pn_c
:       sta deg,x
        inx
        cpx #12
        bcc :+
        ldx #0
:       stx sc_c
        dey
        bne @d
        ldx #PK_N-1
:       jsr deg_at
        sta marks,x
        dex
        bpl :-
        jmp pn_labels

; deg_at: A = the scale's step on the piano's key X (from C-3), 0 none
deg_at: txa
        .assert PK_LOW .mod 12 = 0, error, "deg_at: the piano does not begin at C"
:       cmp #12
        bcc :+
        sbc #12
        bcs :-
:       tay
        lda deg,y
        rts

        .segment "CODE"
; snap: A a note: with SNAP on and a scale, the scale's next one down
snap:   ldx fl+FL_SNAP
        beq @r
        sta jd_n
        ldx #11                 ; (no scale: as it is)
:       lda deg,x
        bne :+
        dex
        bpl :-
        lda jd_n
        rts
:       lda jd_n
        sec
        sbc #PK_LOW
        tax
        jsr deg_at
        bne :+
        dec jd_n
        lda jd_n
        cmp #PK_LOW
        bcs :-
:       lda jd_n
@r:     rts
op_speed:
        jsr sc_byte
        sta arp_sp
        rts
op_hold:
        ldx #0                  ; HOLD: its root, its type, its notes
:       jsr sc_byte
        sta hd_root,x
        inx
        cpx #3
        bcc :-
        stx hold_on
        rts
op_key: jsr sc_byte
        cmp #$80
        bne :+
        lda #12                 ; ANY: -5 to +6
        jsr rnd
        sec
        sbc #5
:       sta trans
        rts
op_ask: jsr sc_byte             ; one of them, not the one asked before
        sta sc_c
        jsr rnd
        tay
        lda (scp),y
        cmp ask_ph
        bne :+
        iny
        cpy sc_c
        bcc :+
        ldy #0
:       lda (scp),y
        sta ask_ph
        lda sc_c
        clc
        adc scp
        sta scp
        bcc :+
        inc scp+1
:       lda ask_ph
        jmp sq_play
op_answer:
        jsr sc_byte
        ldx ask_ph
        bmi @r                  ; (nothing asked)
        pha
        jsr phr_at
        pla
        ldy #P_TAG
        cmp (cp),y
        beq is_right
        bne is_wrong
@r:     rts
op_echo:                        ; its notes, one after another
        jsr sc_byte
        sta ec_n
        ldx #0
        stx ec_i
:       jsr sc_byte
        sta ec_nt,x
        inx
        cpx ec_n
        bcc :-
        lda ec_nt
        jmp want_a
op_want:
        lda #0
        sta ec_n
        jsr sc_byte
want_a: sta want
        lda #1
        sta want_on
        rts
op_set: jsr sc_byte
        tax
        jsr sc_byte
        cmp #2
        bcc :+
        lda fl,x
        eor #1
:       sta fl,x
        jsr draw_btns
        jmp pn_labels

; is_right, is_wrong: an answer: counted (the first counts), said, the
; card's script for it (or its background's), which may say something else
is_right:
        jsr sv_right            ; (the points)
        ldx cur
        lda ct_st,x
        and #CS_WRONG|CS_RIGHT
        bne :+
        lda #CS_FIRST
:       and #CS_FIRST
        ora #CS_RIGHT
        ora ct_st,x
        sta ct_st,x
        ldx #0
        stx want_on
        stx hold_on
        stx sc_on
        lda #<txt_right
        ldy #>txt_right
        ldx #COL_ON
        jsr msg_c
        ldy #C_RIGHT
        jmp run_on
is_wrong:
        lda #<txt_wrong
        ldy #>txt_wrong
wrong_a:
        jsr msg
        jsr sv_wrong
        ldx cur
        lda ct_st,x
        ora #CS_WRONG
        sta ct_st,x
        lda #0
        sta sc_on
        ldy #C_WRONG
        jmp run_on

; judge: the piano played the note A: is it the one wanted?
judge:  ldx want_on
        jeq @r
        sta jd_n
        lda want
        ldx #0                  ; (that note itself)
        cmp #$FF
        beq @heard
        cmp #$C0
        bcs @from
        cmp #$80
        bcc @cmp
        and #$7F                ; a note in any octave
        sta jd_w
        lda jd_n
:       sec
        sbc #12
        bcs :-
        adc #12
        cmp jd_w
        jeq is_right
        bne is_wrong
@from:  sbc #$CC                ; so many semitones from it (carry set)
        tax
@heard: stx jd_w
        ldx ask_ph              ; the last note asked
        bmi @r
        jsr phr_at
        ldy #P_LAST
        lda (cp),y
        clc
        adc trans
        clc
        adc jd_w
@cmp:   cmp jd_n
        beq @ok
        ldx ec_n                ; (ECHO: from the first again)
        beq :+
        ldx #0
        stx ec_i
        ldx ec_nt
        stx want
:       cmp jd_n
        lda #<txt_low
        ldy #>txt_low
        jcs wrong_a             ; (the wanted one is higher)
        lda #<txt_high
        ldy #>txt_high
        jmp wrong_a
@ok:    ldx ec_n                ; ECHO: was it the last?
        beq :+
        inc ec_i
        ldx ec_i
        cpx ec_n
        bcs :+
        lda ec_nt,x
        sta want
@r:     rts
:       jmp is_right

; ---------------------------------------------------------------------------
; TAP: a rhythm tapped back on SPACE. The script gives the times between
; the taps in units (n, their sum E, n of them); what counts is how they
; compare, not the tempo: with U frames in all, each time of d frames is
; right when |d * E - units * U| < U / 2, half a unit off at most

op_tap: jsr sc_byte
        sta tp_n
        jsr sc_byte
        sta tp_e
        ldx #0
:       jsr sc_byte
        sta tp_u,x
        inx
        cpx tp_n
        bcc :-
        lda #1
        sta tp_on
tap_new:
        lda #0                  ; from the first tap
        sta tp_i
tap_r:  rts

; tap_step: once a frame: SPACE pressed is a tap, let go its sound ends;
; no tap for TAP_WAIT frames: from the start again
tap_step:
        lda #KM_SPACE
        jsr held
        beq @up
        lda tp_prev
        bne @time
        inc tp_prev
        lda tp_on
        beq tap_r
        lda map_on
        beq tap_hit
        rts
@up:    lda #0
        sta tp_prev
        lda tp_snd
        beq @time
        lda #0
        sta tp_snd
        lda #TAP_NOTE
        jsr note_up
@time:  lda tp_on
        beq tap_r
        lda tp_i
        beq tap_r
        lda frame
        sec
        sbc tp_last
        cmp #TAP_WAIT
        bcc tap_r
        lda #<txt_slow
        ldy #>txt_slow
        jsr msg
        jmp tap_new

; tap_hit: a tap: its sound, its number on the status line, its time
tap_hit:
        lda #1
        sta tp_snd
        lda #TAP_NOTE
        jsr note_down
        lda frame
        tax
        sec
        sbc tp_last
        stx tp_last
        ldy tp_i
        beq :+
        sta tp_d-1,y
        bne :++
:       jsr msg_none
:       lda tp_i
        asl a
        tay
        iny
        ldx #STA_ROW
        jsr at
        lda #COL_ON
        sta pcol
        inc tp_i
        lda tp_i
        ora #CH_0
        jsr putc
        lda tp_n
        cmp tp_i
        jcs tap_r
; all there: judged
        lda #0
        sta tp_all
        sta tp_all+1
        ldx tp_n
:       lda tp_d-1,x
        clc
        adc tp_all
        sta tp_all
        bcc :+
        inc tp_all+1
:       dex
        bne :--
        lda tp_all+1            ; half a unit
        lsr a
        sta tp_h+1
        lda tp_all
        ror a
        sta tp_h
        ldx #0
@i:     lda tp_all              ; units * U
        sta tp_m
        lda tp_all+1
        sta tp_m+1
        lda tp_u,x
        jsr mul16
        lda tp_p
        sta tp_q
        lda tp_p+1
        sta tp_q+1
        lda tp_e                ; d * E
        sta tp_m
        lda #0
        sta tp_m+1
        lda tp_d,x
        jsr mul16
        lda tp_p                ; the difference: C set: late
        sec
        sbc tp_q
        sta tp_p
        lda tp_p+1
        sbc tp_q+1
        sta tp_p+1
        php
        bcs :+
        lda #0
        sec
        sbc tp_p
        sta tp_p
        lda #0
        sbc tp_p+1
        sta tp_p+1
:       lda tp_p
        cmp tp_h
        lda tp_p+1
        sbc tp_h+1
        bcs @bad
        plp
        inx
        cpx tp_n
        bcc @i
        lda #0
        sta tp_on
        jmp is_right
@bad:   jsr tap_new
        txa                     ; the tap after this time
        clc
        adc #CH_0+2
        sta tap_d1
        sta tap_d2
        plp
        lda #<txt_soon
        ldy #>txt_soon
        bcc :+
        lda #<txt_late
        ldy #>txt_late
:       jmp wrong_a

; mul16: tp_p = A * tp_m (X kept)
mul16:  sta tp_a
        lda #0
        sta tp_p
        sta tp_p+1
        ldy #8
@b:     asl tp_p
        rol tp_p+1
        asl tp_a
        bcc :+
        lda tp_p
        clc
        adc tp_m
        sta tp_p
        lda tp_p+1
        adc tp_m+1
        sta tp_p+1
:       dey
        bne @b
        rts

        .segment "HICODE"
; rnd: A = 0 to A-1, by chance (the raster, the frames, the last one)
rnd:    sta rn_n
        lda seed
        asl a
        asl a
        adc seed
        adc VIC_RASTER
        eor frame
        sta seed
        lsr a
:       cmp rn_n
        bcc :+
        sbc rn_n
        bcs :-
:       rts

; count: A = the questions right the first time
count:  ldx #0
        ldy #0
:       lda ct_st,x
        lsr a
        bcc :+
        iny
:       inx
        cpx #MAX_CARDS
        bcc :--
        tya
        rts
        .segment "CODE"

; ---------------------------------------------------------------------------
; The phrases: MIDIPLAY's compact form (docs/MIDI.md), 96 ticks a quarter,
; played by the frame IRQ

; phr_at: cp = the phrase X
phr_at: lda STK+H_TPHR
        sta cp
        lda STK+H_TPHR+1
        jmp tab_at

k_again:
again:  lda last_ph             ; the last phrase once more
        cmp #$FD
        jeq ab_go               ; (AB)
        cmp #$FE
        jeq mo_go               ; (MINE)
        bcc sq_play
        rts

; sq_play: the phrase A from its start, in the key trans
sq_play:
        sta last_ph
        lda #0                  ; (listening: no taps counted)
        sta tp_on
        sta rc_st
        jsr sh_reset
        jsr sq_stop
        ldx last_ph
        jsr phr_at
        ldx #1                  ; its ticks a frame, this machine's
        ldy #P_INC+1
        lda ntsc
        beq :+
        ldy #P_INC+3
:       lda (cp),y
        sta sq_inc,x
        dey
        dex
        bpl :-
        jsr sq_load
        lda trans
        sta sq_tr
        lda #$80
        sta sq_acc
        lda sq_n
        sta sq_on               ; (last: the IRQ starts it)
        rts

; sq_load: the tracks of the phrase at cp, from their start
sq_load:
        ldy #P_TRACKS
        lda (cp),y
        sta sq_n
        ldy #P_TRK
        ldx #0
:       lda (cp),y
        sta sq_lo,x
        iny
        lda (cp),y
        clc
        adc #>STK
        sta sq_hi,x
        iny
        lda #0
        sta sq_rl,x
        sta sq_rh,x
        sta sq_pend,x
        sta sq_prog,x
        inx
        cpx sq_n
        bcc :-
        rts

; sq_stop: the phrase stopped, its notes let go
sq_stop:
        jsr mo_stop
        php
        sei
        lda #0
        sta sq_on
        sta ab_on
        jsr sq_quiet
        plp
        rts

sq_quiet:                       ; (IRQ off) its notes let go
        ldx vlast
:       lda v_state,x
        cmp #1
        bne :+
        lda v_ch,x
        beq :+                  ; (the user's: kept)
        jsr voice_off
:       dex
        bpl :--
        rts

; sq_frame: (the IRQ) a frame of the phrase: each track's wait less this
; frame's ticks; at 0 or below its events. sq_on: the tracks not ended
sq_frame:
        lda sq_on
        ora ab_on
        beq @r
        lda sq_acc
        clc
        adc sq_inc
        sta sq_acc
        lda sq_inc+1
        adc #0
        sta sq_t
        lda ab_on
        beq @p
        jsr ab_step
        bcs @r                  ; (this frame's done)
        lda sq_on
        beq @r
@p:     ldx sq_n
        dex
@t:     stx sq_x
        lda sq_hi,x
        beq @n                  ; (ended)
        jsr sq_track
@n:     ldx sq_x
        dex
        bpl @t
@r:     rts

sq_track:
        lda sq_rl,x
        sec
        sbc sq_t
        sta sq_rl,x
        bcs :+
        dec sq_rh,x
:       lda sq_lo,x
        sta sqp
        lda sq_hi,x
        sta sqp+1
@due:   lda sq_rh,x             ; 0 or below: due
        bmi @go
        ora sq_rl,x
        bne @keep
@go:    lda sq_pend,x
        beq @next
        lda #0
        sta sq_pend,x
        jsr sq_get
        jsr sq_note
        ldx sq_x
@next:  jsr sq_get
        cmp #$FF
        beq @esc
        cmp #$FE
        beq @wait
        inc sq_pend,x           ; a wait, then a note
        cmp #$F0
        bcc @short
        sbc #$F0
        pha
        jsr sq_get
        jsr sq_add
        pla
        clc
        adc sq_rh,x
        sta sq_rh,x
        jmp @due
@short: jsr sq_add
        jmp @due
@wait:  jsr sq_get
        jsr sq_add
        jsr sq_get
        clc
        adc sq_rh,x
        sta sq_rh,x
        jmp @due
@esc:   jsr sq_get
        cmp #$10
        bne @end                ; ($15, or one stack.py does not write)
        jsr sq_get
        sta sq_prog,x
        jmp @next
@end:   lda #0
        sta sq_hi,x
        dec sq_on
        rts
@keep:  lda sqp
        sta sq_lo,x
        lda sqp+1
        sta sq_hi,x
        rts

sq_get: ldy #0
        lda (sqp),y
        inc sqp
        bne :+
        inc sqp+1
:       rts
sq_add: clc                     ; the wait += A
        adc sq_rl,x
        sta sq_rl,x
        bcc :+
        inc sq_rh,x
:       rts

; sq_note: the note byte A (bit 7: off) of the track sq_x
sq_note:
        bit sk_on
        jmi sk_note             ; (ab_seek)
        pha
        and #$7F
        clc
        adc sq_tr
        sta d1
        sta vnote
        ldy sq_x
        lda sq_prog,y
        sta vins
        iny                     ; (channel 0 is the user's)
        sty chan
        pla
        bpl :+
        jmp note_off
:       lda d1
        jsr nr_new
        ; (and on)
; play: note_play on the first SID while it has a voice not held; the
; second only for a fourth note: two notes compared, or beating, must
; sound from one chip
play:   ldx #2
:       lda v_state,x
        cmp #1
        bne :+
        dex
        bpl :-
        jmp note_play
:       lda vlast
        pha
        lda #2
        sta vlast
        jsr note_play
        pla
        sta vlast
        rts

; nr_new: the note A begins: for the readout (note_show)
nr_new: ldx nr_a
        stx nr_b
        sta nr_a
        ldx nr_n
        cpx #2
        bcs :+
        inc nr_n
:       ldx #1
        stx nr_chg
        ldx chan                ; SHAPE's: the user's, the first track's
        cpx #2
        bcs @r
        ldx sh_n
        cpx #SH_MAX
        bcc :+
        jsr sh_reset
        tax
        lda nr_a
:       sta sh_nt,x
        inc sh_n
@r:     rts

; ---------------------------------------------------------------------------
; STAFF: the notes sounding on a grand staff (common/staff.inc), in sprites
; 4-6 at the right of the card; READ's note until the next one. What LIGHTS
; hides on the piano (a question's phrase) it does not show either

        .segment "HICODE"
ST_COL   = 35
ST_ROW   = 0
ST_ROWV  = st_rowv
ST_SN    = 4
ST_SPR   = $2880
st_buf   = ch_names             ; (256: the chooser's, never at once)
.define ST_CODE "HICODE"
.define ST_CODE2 "HICODE"
.define ST_RODATA "RODATA"
.define ST_BSS "BSS"
        .pushseg
        .include "staff.inc"
        .popseg

it_staff:
        asl a
        asl a
        asl a
        sta st_rowv
        lda #1
        sta st_here
        lda #PTR_BIT|ST_BITS
        sta st_keep
        jmp st_on

staff_step:                     ; (once a frame)
        lda st_here
        beq @r
        lda map_on
        beq @on
        lda st_vis              ; the map over it
        beq @r
        lda #0
        sta st_vis
        php
        sei
        lda VIC_SPREN
        and #<~ST_BITS
        sta VIC_SPREN
        plp
@r:     rts
@on:    ldx #INSTR_NV-1
@v:     ldy #0
        lda v_state,x
        cmp #1
        bne :+
        lda v_ch,x              ; (as lights')
        beq @k
        lda fl+FL_LIGHTS
        beq :+
@k:     ldy v_key,x
:       tya
        cmp st_k,x
        beq :+
        sta st_k,x
        inc st_chg
:       dex
        bpl @v
        lda st_vis
        eor #1
        ora st_chg
        beq @r
        lda #1
        sta st_vis
        jmp staff

st_has: lda st_n                ; note st_n shown? (X, Y free)
        cmp st_rd
        beq @y
        ldx #INSTR_NV-1
:       cmp st_k,x
        beq @y
        dex
        bpl :-
        lda #0
        rts
@y:     lda #1
        rts

; READ low, how many, 1: the black ones too: a note by chance on the staff,
; not the one before, to be played
op_read:
        jsr sc_byte
        sta rd_lo
        jsr sc_byte
        sta rd_n
        jsr sc_byte
        sta rd_sh
@a:     lda rd_n
        jsr rnd
        clc
        adc rd_lo
        cmp st_rd
        beq @a
        tay
        ldx rd_sh
        bne @ok
        sec                     ; a black one?
:       sbc #12
        bcs :-
        adc #12
        tax
        lda st_d,x
        bmi @a
@ok:    sty st_rd
        inc st_chg
        lda #0
        sta ec_n
        tya
        jmp want_a

; ANY n, cards: to one of them by chance, not this one
op_any: jsr sc_byte
        sta rd_n
@a:     lda rd_n
        jsr rnd
        tay
        lda (scp),y
        cmp cur
        beq @a
        ldx #0
        stx sc_on
        jmp go_card
        .segment "CODE"

; ---------------------------------------------------------------------------
; The user's notes: the C64's keys (KLANG's places), the mouse

; kscan: mat, a bit set for each key held; the lines a joystick or the
; mouse in port 1 holds low are not keys (KLANG's)
kscan:  php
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

        .pushseg                ; (CODE is full: the icon, 0.86)
        .segment "HICODE"
; piano: each of the piano's keys pressed: its note on; let go: off. No
; new note with C= held, on a card without a piano, or over the map
piano:  lda #KM_CBM
        jsr held
        bne :+
        lda p_on
        beq :+
        lda map_on
        eor #1
:       and #1                  ; (held: a bit; KM_CBM's is not bit 0)
        sta pk_ok
        ldx #NPK-1
@k:     stx pk_i
        lda pk_place,x
        jsr held
        beq @up
        lda pk_ok
        beq @n
        ldx pk_i
        lda pk_off,x
        bne @n                  ; (a button's key)
        lda pk_note,x
        bpl @n                  ; (held already)
        lda pk_semi,x
        clc
        adc #PK_LOW
        jsr snap
        ldx pk_i
        sta pk_note,x
        ldx fl+FL_ARP           ; (arp_step plays it)
        bne @n
        jsr note_down
        jmp @n
@up:    ldx pk_i
        lda pk_note,x
        bmi @n
        pha
        lda #$FF
        sta pk_note,x
        pla
        jsr note_up             ; (ARP: none such sounds, or it stops)
@n:     ldx pk_i
        dex
        bpl @k
        rts
        .popseg

; arp_step: ARP: once a frame: the next of the keys held, upwards and
; round, arp_sp frames each; faster than ARP_SOFT the pitch alone moves
arp_step:
        lda fl+FL_ARP
        jeq arp_off
        lda #$FF                ; the lowest held, the next above
        sta arp_lo
        sta arp_nx
        ldx #NPK-1
@k:     lda pk_note,x
        bmi @n
        cmp arp_lo
        bcs :+
        sta arp_lo
:       cmp arp_cur
        bcc @n
        beq @n
        cmp arp_nx
        bcs @n
        sta arp_nx
@n:     dex
        bpl @k
        lda arp_lo
        jmi arp_off             ; (none held)
        dec arp_sp+1
        beq @go
        bpl @r
@go:    lda arp_sp
        sta arp_sp+1
        lda arp_nx
        bpl :+
        lda arp_lo
:       sta arp_nx
        cmp arp_cur
        beq @r                  ; (one key: it goes on)
        lda arp_sp
        cmp #ARP_SOFT
        bcs @new
        lda arp_cur
        beq @new
        sei                     ; the voice of it goes to the next
        ldx nvoices
@v:     dex
        bmi @none
        lda v_ch,x
        bne @v
        lda v_state,x
        cmp #1
        bne @v
        lda v_key,x
        cmp arp_cur
        bne @v
        stx vx
        lda arp_nx
        sta arp_cur
        sta v_key,x
        sta v_note,x
        sta v_wn,x
        ldy v_ipl,x
        sty zt
        ldy v_iph,x
        sty zt+1
        jsr note_freq
        ldx vx
        lda vf
        sta v_fbl,x
        sta v_fcl,x
        lda vf+1
        sta v_fbh,x
        sta v_fch,x
        lda #0
        sta v_gn,x
        cli
@r:     rts
@none:  cli
@new:   jsr arp_up
        lda arp_nx
        sta arp_cur
        jmp note_down
arp_off:
        lda #1
        sta arp_sp+1
arp_up: lda arp_cur             ; its note off
        beq :+
        ldx #0
        stx arp_cur
        jmp note_up
:       rts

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
        .assert (KM_CBM & 7) <> 0, error, "piano: C= is not bit 0"

; note_down, note_up: the user's note A on (the first instrument), off
note_down:
        sei
        sta d1
        sta vnote
        ldx #0
        stx chan
        stx vins
        jsr nr_new
        jsr play
        cli
        lda rc_st
        beq :+
        jsr rc_down
:       lda nr_a
        jmp judge
note_up:
        ldx rc_st
        cpx #2
        bne :+
        jsr rc_up
:       sei
        sta d1
        lda #0
        sta chan
        jsr note_off
        cli
        rts

; ---------------------------------------------------------------------------
; The instrument engine (docs/SOUND.md), shared with MIDIPLAY and KLANG

        .segment "HICODE"
DRUM_CH = $FF                   ; (no channel is drums)
lib_w   = STK+H_WAVE
lib_n   = STK+H_INS
        .include "instr.inc"
        rts                     ; (voices_reset's end)
        .include "sidfind.inc"

        .segment "RODATA"
        .include "notes_tab.inc"
        .include "cards_hz.inc"
        .segment "CODE"

; detect_system: ntsc = 1 on a 60 Hz machine (KLANG's)
detect_system:
        lda #0
        sta ntsc
@w1:    lda VIC_RASTER
        bne @w1
@w2:    lda VIC_CTRL1
        bpl @w2                 ; line 256 or more
@w3:    lda VIC_RASTER
        cmp #$20
        bcs @pal
        lda VIC_CTRL1
        bmi @w3
        inc ntsc
@pal:   rts

; ---------------------------------------------------------------------------
; The IRQ: once a frame, at IRQ_LINE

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

irq_off:                        ; the KERNAL's IRQ from CIA 1 again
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
        lda quiet               ; (a stack being loaded: no sound)
        bne :+
        jsr voices_frame        ; (first: the gates in time)
        jsr sq_frame
:       jsr UDTIM               ; the clock (and the STOP flag)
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
; The mouse

; pointer: shown when the mouse first moves
pointer:
        lda mdx
        ora mdy
        beq :+
        lda mouse_on
        bne :+
        inc mouse_on
        jsr pointer_on
:       rts

; click: the left button: just pressed: carry set, A a key (the close
; box, the shell's buttons), or done here (a button, the map); held on
; the piano: its key plays, others as the pointer moves over them
click:  lda in_p1
        and #MB_LEFT
        ldx mouse_on
        bne :+
        lda #0
:       tax
        eor mb_prev
        stx mb_prev
        and mb_prev
        beq @held
        jsr mouse_cell
        ldx mc_col
        lda mc_row
        bne :+
        cpx #0
        bne @no
        lda #KEY_CLOSE
        sec
        rts
:       cmp #BAR_ROW
        bne :+
        lda bar_key,x
        beq @no
        sec
        rts
:       ldy map_on
        beq :+
        jsr map_click
        clc
        rts
:       ldy bt_n                ; a button?
        beq @pn
:       dey
        lda bt_row,y
        cmp mc_row
        bne :+
        lda mc_col
        cmp bt_col,y
        bcc :+
        cmp bt_end,y
        bcs :+
        tya
        tax
        jsr press
        clc
        rts
:       cpy #0
        bne :--
@pn:    lda #1                  ; the piano, while held
        sta mb_pn
@held:  lda mb_prev
        and #MB_LEFT
        beq @up
        lda mb_pn
        beq @no
        jsr mouse_key           ; A its key ($FF none)
        cmp mnote
        beq @no
        pha
        jsr @off
        pla
        sta mnote
        bmi @no
        jsr snap
        sta msnd                ; (what sounds)
        jsr note_down
@no:    clc
        rts
@up:    lda #0
        sta mb_pn
        jsr @off
        clc
        rts
@off:   lda mnote
        bmi :+
        lda msnd
        jsr note_up
        lda #$FF
        sta mnote
:       rts

; mouse_key: A = the piano's key under the pointer, $FF none
mouse_key:
        jsr mouse_cell
        lda p_on
        beq @none
        lda mc_row              ; rows 1-3 of it: the black keys too
        sec
        sbc p_row
        beq @none
        bcc @none
        cmp #6
        bcs @none
        sta mk_r
        php
        sei
        lda px+1                ; x from the first white key
        sta mk_h
        lda px
        plp
        sec
        sbc #P_COL*8
        sta mk_x
        lda mk_h
        sbc #0
        bmi @none
        lsr a
        lda mk_x
        ror a
        lsr a
        lsr a
        lsr a
        tay                     ; the white key
        cpy #17
        bcs @none
        lda mk_r
        cmp #4
        bcs @white
        lda mk_x
        and #15
        cmp #12
        bcs @r
        cmp #4
        bcs @white
        dey                     ; its left edge: the black one there?
        bmi :+
        ldx wh_blk,y
        bne @black
:       iny
@white: lda wh_semi,y
        clc
        adc #PK_LOW
        rts
@r:     ldx wh_blk,y
        beq @white
@black: lda wh_semi,y
        clc
        adc #PK_LOW+1
        rts
@none:  lda #$FF
        rts

; ---------------------------------------------------------------------------
; Drawing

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
        jsr draw_bar
        lda have
        beq :+
        jmp draw_card
:       rts

; draw_title: the close box, CARDS and its version, the stack's name
draw_title:
        ldx #39
:       lda #CH_STRIPES
        sta SCREEN,x
        lda #COL_PAPER
        sta COLRAM,x
        dex
        bpl :-
        sta pcol
        lda #CH_CLOSE
        sta SCREEN
        lda #CH_BLOCK
        sta SCREEN+1
        ldx #0
        ldy #2
        jsr at
        lda #<txt_title
        ldy #>txt_title
        jsr puts
        lda have
        beq :+
        lda STK+H_TITLE
        ldy STK+H_TITLE+1
        jsr puts_s
        lda #CH_BLOCK
        jsr putc
:
.ifdef FEEDBACK
        jsr fb_icon             ; the @ in the title bar's corner
.endif
        rts

; draw_bar: the shell's buttons (txt_bar: {K the key K, then its name in
; the key's colour up to the }, its label up to a space), their keys by
; column in bar_key
draw_bar:
        ldx #BAR_ROW
        ldy #0
        jsr at
        sty key
        ldx #0
@n:     lda txt_bar,x
        beq @r
        inx
        cmp #'{'
        bne :+
        lda txt_bar,x
        inx
        sta key
        lda #COL_KEY
        sta pcol
        bne @n
:       cmp #'}'
        bne :+
        lda #COL_BTN
        sta pcol
        bne @n
:       cmp #' '
        bne :+
        lda #COL_PAPER
        sta pcol
        lda #0
        sta key
        lda #CH_BLOCK
:       ldy cx
        pha
        lda key
        sta bar_key,y
        pla
        jsr putc
        jmp @n
@r:     rts

; clear_rows: the card's rows and its title's blank
clear_rows:
        ldx #HEAD_ROW
@r:     ldy #0
        jsr at
        ldy #39
:       lda #CH_BLOCK
        sta (dp),y
        lda #COL_PAPER
        sta (ep),y
        dey
        bpl :-
        inx
        cpx #C_ROW+C_ROWS
        bcc @r
        rts

; draw_card: the card cur: its title, its place, its items
draw_card:
        jsr clear_rows
        ldx #HEAD_ROW
        ldy #1
        jsr at
        lda #COL_SEL
        sta pcol
        lda #CH_BLOCK
        jsr putc
        ldx cur
        jsr card_at
        clc
        lda cp
        adc #C_TITLE
        ldy cp+1
        bcc :+
        iny
:       jsr puts
        lda #CH_BLOCK
        jsr putc
        ldx #HEAD_ROW           ; "3 OF 18"
        ldy #31
        jsr at
        lda #COL_PAPER
        sta pcol
        ldx cur
        inx
        txa
        jsr put_2r
        lda #<txt_of
        ldy #>txt_of
        jsr puts
        lda STK+H_CARDS
        jsr put_dec

; draw_items: the items shown: the background's, then the card's; the
; buttons' table
draw_items:
        lda #0
        sta bt_n
        sta p_on
        sta n_on
        sta c_on
        sta sh_on
        sta st_here
        ldx #PTR_BIT
        stx st_keep
        ldx #NPK-1
:       sta pk_off,x
        dex
        bpl :-
        ldx cur
        jsr card_at
        ldy #C_BACK
        lda (cp),y
        sta bk
        beq :+
        tax
        dex
        jsr back_at
        jsr @items
        ldx cur
        jsr card_at
:       jsr @items
        jsr draw_btns           ; (the piano after them: a button's digit
        jmp pn_labels           ;  is not one of its keys)

@items: ldy #C_TITLE-1          ; past the title
:       iny
        lda (cp),y
        bne :-
        iny
        tya
        clc
        adc cp
        sta ip
        lda cp+1
        adc #0
        sta ip+1
@i:     ldy #0
        lda (ip),y
        beq @r
        tax
        ldy #2
        lda (ip),y              ; its group shown?
        and shown
        beq @nx
        cpx #T_STAFF+1
        bcs @nx                 ; (a newer stack's)
        lda it_hi-1,x
        sta sc_jmp+1
        lda it_lo-1,x
        sta sc_jmp
        ldy #3
        lda (ip),y              ; (its row)
        jsr @do
@nx:    ldy #1
        lda (ip),y
        clc
        adc ip
        sta ip
        bcc @i
        inc ip+1
        bne @i
@r:     rts
@do:    jmp (sc_jmp)
it_lo:  .byte <it_text, <it_btn, <it_piano, <it_note, <it_chord, <it_shape, <it_staff
it_hi:  .byte >it_text, >it_btn, >it_piano, >it_note, >it_chord, >it_shape, >it_staff

; it_text: row, column, colour, the text: 0 its end, 1 a new line, 2 the
; highlight on or off, 3 and 4 the right answers, the questions
it_text:
        sta tx_r
        ldy #4
        lda (ip),y
        sta tx_c
        iny
        lda (ip),y
        tax
        lda cols,x
        sta tx_col
        sta pcol
        lda #5
        sta tx_y
@line:  ldx tx_r
        ldy tx_c
        jsr at
@n:     inc tx_y
        ldy tx_y
        lda (ip),y
        beq @r
        cmp #7
        bcs @ch
        cmp #1
        bne :+
        inc tx_r
        bne @line
:       cmp #2
        bne :+
        lda pcol
        cmp #COL_ON
        beq @off
        lda #COL_ON
        bne @set
@off:   lda tx_col
@set:   sta pcol
        jmp @n
:       cmp #3
        bne :+
        jsr count
        jmp :++++
:       cmp #5                  ; {STARS:NAME}
        bne :+
        jsr tx_stars
        jmp @n
:       cmp #6                  ; {TOTAL}
        bne :+
        jsr tx_total
        jmp @n
:       lda STK+H_QUEST
:       jsr put_dec
        jmp @n
@ch:    jsr putc
        jmp @n
@r:     rts
cols:   .byte COL_PAPER, COL_SEL, COL_ON, COL_KEY, COL_BTN

; it_btn: row, column, its key, 1 + its flag (0: none), its script, the
; key's name's length, the name and the label: into the table
it_btn: ldx bt_n
        cpx #MAX_BTN
        bcs @r
        inc bt_n
        sta bt_row,x
        lda ip
        sta bt_lo,x
        lda ip+1
        sta bt_hi,x
        ldy #4
        lda (ip),y
        sta bt_col,x
        iny
        lda (ip),y
        sta bt_code,x
        ldy #1                  ; its last column + 1: + 3 + the text's
        lda (ip),y              ;  length (the item's less 11)
        sec
        sbc #8
        clc
        adc bt_col,x
        sta bt_end,x
        ldy #NDIG-1             ; a digit the piano has: not the piano's
        lda bt_code,x
:       cmp dig_c,y
        beq :+
        dey
        bpl :-
        rts
:       ldx dig_i,y
        lda #1
        sta pk_off,x
@r:     rts
dig_c:  .byte "2356790"
NDIG = * - dig_c
dig_i:  .byte 18, 20, 23, 25, 27, 30, 32 ; (pk_place's order)

; draw_btns: the buttons: " K LABEL ": the key's name in its colour, the
; rest grey, green when its flag is on, cyan when chosen
draw_btns:
        lda map_on
        jne @r
        ldx #0
@b:     stx bi
        cpx bt_n
        bcs @r
        lda bt_lo,x
        sta cp
        lda bt_hi,x
        sta cp+1
        ldy #6                  ; its colour
        lda (cp),y
        tay
        lda #COL_BTN
        cpy #0
        beq :+
        lda fl-1,y
        beq :+
        lda #COL_ON
        bne :++
:       lda #COL_BTN
:       ldy bt_code,x
        cpy foc
        bne :+
        lda #COL_SEL
:       sta bcol
        ldy bt_col,x
        lda bt_row,x
        tax
        jsr at
        lda bcol
        sta pcol
        lda #CH_BLOCK
        jsr putc
        ldy #9
        lda (cp),y
        sta sc_c                ; (the key's name's length)
        lda #COL_KEY
        sta pcol
@k:     iny
        lda (cp),y
        jsr putc
        dec sc_c
        bne @k
        lda bcol
        sta pcol
        lda #CH_BLOCK
        jsr putc
@l:     iny
        lda (cp),y
        beq :+
        jsr putc
        jmp @l
:       lda #CH_BLOCK
        jsr putc
        ldx bi
        inx
        jne @b
@r:     rts

; ---------------------------------------------------------------------------
; The piano: 17 white keys of two columns from P_COL, seven rows from
; p_row: the black keys' letters or names, the black keys (3 rows), the
; white keys' ends (2, a letter on each), their names; the row below,
; with STEPS: the steps' digits

it_piano:
        sta p_row
        sta p_on
        ldx #1                  ; the rows with the black keys
@rows:  stx tx_r
        txa
        clc
        adc p_row
        tax
        ldy #P_COL-1
        jsr at
        lda #COL_PAPER
        sta pcol
        lda #G_LINE             ; (the line left of the first)
        jsr putc
        ldx #0
@w:     lda tx_r
        cmp #4
        beq @four
        bcs @five
        txa                     ; the left half: a black key before it?
        beq :+
        lda wh_blk-1,x
:       beq :+
        lda #G_BLK_L
        bne :++
:       lda #G_WHITE
:       jsr putc
        lda wh_blk,x
        beq :+
        lda #G_BLK_R
        bne @p
:       lda #G_LINE
        bne @p
@four:  lda #G_WHITE
        jsr putc
        lda #G_LINE
        bne @p
@five:  lda #G_END_L
        jsr putc
        lda #G_END_R
@p:     jsr putc
        inx
        cpx #17
        bcc @w
        ldx tx_r
        inx
        cpx #6
        bcc @rows
        rts

; pn_labels: the letters and names on it, the marked keys' names in cyan.
; The row below the piano is written only when STEPS is on, or was (pn_was)
pn_labels:
        lda p_on
        jeq @r
        lda map_on
        jne @r
        lda pn_und
        sta pn_was
        lda #0
        sta pn_und
        ldx #PK_N-1
@k:     stx pn_i
        lda sm_wh,x             ; the white key at or before it
        asl a
        adc #P_COL
        sta pn_c
        lda sm_blk,x
        jne @blk
        lda #4                  ; a white key: its letter, on it
        jsr @at
        ldy #COL_KEY
        jsr @cap
        bne :+
        ldy #COL_PAPER
        lda #G_WHITE
:       sty pcol
        jsr putc
        lda #6                  ; its name, below it (C with its octave)
        jsr @at
        jsr @name
        bcs :+
        jsr @two
        jmp @low
:       lda sm_nam,x
        jsr putc
        ldy #CH_BLOCK
        lda sm_nam,x
        cmp #fbyte 'C'
        bne :+
        ldy #CH_0+3
        cpx #12
        bcc :+
        iny
        cpx #24
        bcc :+
        iny
:       tya
        cmp #CH_BLOCK
        bne :+
        ldx #COL_PAPER          ; (the letter alone coloured)
        stx pcol
:       jsr putc
@low:   lda fl+FL_STEPS         ; the row below: its step
        bne @dig
        lda pn_was              ; (or no more)
        jeq @n
        bne @dig0
@blk:   inc pn_c                ; a black one, above it: its name when it
        lda #0                  ;  is marked, else its letter
        jsr @at
        ldx pn_i
        lda marks,x
        beq @bl
        lda #COL_SEL
        sta pcol
        lda sm_nam,x
        jsr putc
        lda #fbyte '#'
        jsr putc
        jmp @low
@bl:    jsr @two
        lda #0
        jsr @at
        ldy #COL_KEY
        jsr @cap
        beq @low
        sty pcol
        inc cx                  ; (the letter at the right)
        jsr putc
        jmp @low
@dig:   inc pn_und
@dig0:  lda #7
        jsr @at
        lda #COL_PAPER
        sta pcol
        lda fl+FL_STEPS
        beq :+
        ldx pn_i
        jsr deg_at
        beq :+
        ora #CH_0
        bne :++
:       lda #CH_BLOCK
:       jsr putc
@n:     ldx pn_i
        dex
        bmi @r
        jmp @k
@r:     rts
@at:    clc                     ; the row A of it, the key's column
        adc p_row
        tax
        ldy pn_c
        jmp at
@two:   lda #COL_PAPER          ; blank
        sta pcol
        lda #CH_BLOCK
        jsr putc
        jmp putc
@name:  ldx pn_i                ; carry set: its name is shown, its colour
        lda #COL_SEL
        sta pcol
        lda marks,x
        bne :+
        lda #COL_PAPER
        sta pcol
        lda fl+FL_NAMES
:       cmp #1
        rts
@cap:   lda fl+FL_KEYS          ; A its letter (Z set: not shown; Y kept)
        beq :+
        ldx pn_i
        lda sm_pk,x
        tax
        lda pk_off,x
        eor #1
        beq :+
        ldx pn_i
        lda sm_cap,x
:       rts

; lights: the voices' sprites 1-6 on the keys that sound: the lesson's
; notes (LIGHTS on) in one colour, the user's in another
lights: ldx #0
        stx lt_en
        stx lt_hi
@v:     ldy #0
        cpx nvoices
        jcs @no
        cpx #ST_SN-1            ; (4-6: the staff's, when the card has one)
        bcc :+
        lda st_here
        jne @no
:       lda p_on
        jeq @no
        lda map_on
        jne @no
        lda v_state,x
        cmp #1
        jne @no
        lda v_lay,x
        bne @no
        lda #COL_USER
        ldy v_ch,x
        beq :+
        lda fl+FL_LIGHTS
        beq @no
        lda #COL_TEACH
:       sta VIC_SPR0COL+1,x
        lda v_key,x
        sec
        sbc #PK_LOW
        bcc @no
        cmp #PK_N
        bcs @no
        tay
        lda sm_blk,y            ; its picture, its row
        beq :+
        lda #SPR_BLACK/64
        sta SPR_PTRS+1,x
        lda #1
        bne :++
:       lda #SPR_WHITE/64
        sta SPR_PTRS+1,x
        lda #4
:       clc
        adc p_row
        asl a
        asl a
        asl a
        adc #50
        pha
        lda sm_wh,y             ; x: 24 + 8 x its column (a black one: 12
        asl a                   ;  to the right)
        asl a
        asl a
        asl a
        sta lt_x
        lda #0
        rol a
        sta lt_t
        lda sm_blk,y
        beq :+
        lda #12
:       clc
        adc #24+P_COL*8
        adc lt_x
        sta lt_x
        bcc :+
        inc lt_t
:       txa
        asl a
        tay
        lda lt_x
        sta VIC+2,y
        pla
        sta VIC+3,y
        lda lt_t
        lsr a
        ror lt_hi
        sec
        ror lt_en
        jmp @nx
@no:    lsr lt_hi
        lsr lt_en
@nx:    inx
        cpx #INSTR_NV
        jcc @v
        lsr lt_hi               ; (bits 2-7 now: sprites 1-6 are 1-6)
        lsr lt_en
        php                     ; (the pointer's bits: the IRQ's too)
        sei
        lda VIC_SPRXHI
        and st_keep
        ora lt_hi
        sta VIC_SPRXHI
        lda VIC_SPREN
        and st_keep
        ora lt_en
        sta VIC_SPREN
        plp
        rts

; ---------------------------------------------------------------------------
; The readout: the last note's name, frequency and SID number; from the
; one before, the semitones and about the ratio

it_note:
        sta n_row
        lda #1
        sta n_on
        sta nr_chg
        rts

note_show:
        lda nr_chg
        beq @r
        lda n_on
        beq @r
        lda map_on
        bne @r
        php
        sei
        lda #0
        sta nr_chg
        lda nr_a
        sta ns_a
        lda nr_b
        sta ns_b
        ldy nr_n
        plp
        sty ns_n
        ldx n_row
        jsr blank_row
        ldx n_row
        inx
        jsr blank_row
        lda ns_n
        bne :+
@r:     rts
:       ldx n_row
        ldy #2
        jsr at
        lda #COL_ON
        sta pcol
        lda ns_a                ; its name
        ldx #$FF
:       inx
        sec
        sbc #12
        bcs :-
        adc #12
        tay
        lda sm_nam,y
        jsr putc
        lda sm_blk,y
        beq :+
        lda #fbyte '#'
        .byte $2C
:       lda #fbyte '-'
        jsr putc
        dex
        txa
        jsr put_dig
        lda #COL_PAPER
        sta pcol
        lda ns_a                ; its frequency, in Hz
        sec
        sbc #36
        bcc @sid
        cmp #61
        bcs @sid
        tax
        inc cx
        inc cx
        lda hz_lo,x
        sta num
        lda hz_hi,x
        sta num+1
        lda #1
        jsr put_num
        lda #<txt_hz
        ldy #>txt_hz
        jsr puts
@sid:   lda #<txt_sid
        ldy #>txt_sid
        jsr puts
        ldx ns_a
        lda nt_pal_lo,x
        sta num
        lda nt_pal_hi,x
        sta num+1
        lda ntsc
        beq :+
        lda nt_ntsc_lo,x
        sta num
        lda nt_ntsc_hi,x
        sta num+1
:       lda #0
        jsr put_num
        ldx ns_n                ; from the note before
        dex
        jeq @end
        ldx n_row
        inx
        ldy #2
        jsr at
        lda #<txt_up
        ldy #>txt_up
        sta cp
        sty cp+1
        lda ns_a
        sec
        sbc ns_b
        beq @same
        bcs :+
        eor #$FF
        adc #1
        ldx #<txt_down
        stx cp
        ldx #>txt_down
        stx cp+1
:       sta ns_d
        lda cp                  ; "7 SEMITONES UP"
        pha
        lda cp+1
        pha
        lda ns_d
        jsr put_dec
        lda #<txt_semi
        ldy #>txt_semi
        jsr puts
        lda ns_d
        cmp #1
        beq :+
        lda #fbyte 'S'
        jsr putc
:       pla
        tay
        pla
        jsr puts
        ldx ns_d                ; about its ratio
        cpx #13
        bcs @end
        lda fl+FL_IVAL          ; (or its name)
        bne @name
        lda rat_a,x
        beq @end
        lda #<txt_ratio
        ldy #>txt_ratio
        jsr puts
        ldx ns_d
        lda rat_a,x
        jsr put_dec
        lda #fbyte ':'
        jsr putc
        ldx ns_d
        lda rat_b,x
        jmp put_dec
@name:  lda #fbyte ':'
        jsr putc
        inc cx
        ldx ns_d
        lda iv_lo-1,x
        ldy iv_hi-1,x
        jmp puts
@same:  lda #<txt_same
        ldy #>txt_same
        jsr puts
@end:   rts

        ;     0  1   2  3  4  5  6  7  8  9  10  11  12
rat_a:  .byte 0, 16, 9, 6, 5, 4, 0, 3, 8, 5, 16, 15, 2
rat_b:  .byte 0, 15, 8, 5, 4, 3, 0, 2, 5, 3, 9,  8,  1
        .define IVS iv1, iv2, iv3, iv4, iv5, iv6, iv7, iv8, iv9, iv10, iv11, iv12
iv_lo:  .lobytes IVS
iv_hi:  .hibytes IVS

; ---------------------------------------------------------------------------
        .segment "HICODE"

; AB P Q: two phrases of one length, round and round, the one FL_B says
; sounding; the other one from the same place at once when it changes

op_ab:  ldx #0                  ; the two, then their ticks
:       jsr sc_byte
        sta ab_p,x
        inx
        cpx #4
        bcc :-
ab_go:  php
        sei
        ldx fl+FL_B
        stx ab_cur
        lda ab_p,x
        jsr sq_play
        lda #$FD                ; (SPACE: from the start)
        sta last_ph
        lda #0
        sta ab_el
        sta ab_el+1
        inc ab_on
        plp
        rts

; ab_step: (the IRQ, once a frame) C set: from its start again, or changed
ab_step:
        lda ab_el
        clc
        adc sq_t
        sta ab_el
        bcc :+
        inc ab_el+1
:       sec
        sbc ab_len
        tax
        lda ab_el+1
        sbc ab_len+1
        bcc :+
        sta ab_el+1
        stx ab_el
        bcs ab_seek
:       lda fl+FL_B
        cmp ab_cur
        bne ab_seek
        clc
        rts

; ab_seek: the version FL_B says, ab_el ticks in: its events so far run
; through without sound (sk_note), the notes then still held begun
ab_seek:
        lda cp                  ; (the main program's)
        pha
        lda cp+1
        pha
        jsr sq_quiet
        ldx fl+FL_B
        stx ab_cur
        lda ab_p,x
        tax
        jsr phr_at
        jsr sq_load
        pla
        sta cp+1
        pla
        sta cp
        lda sq_n
        sta sq_on
        lda #0
        sta sq_t
        sta sk_n
        lda #$80
        sta sk_on
        ldx sq_n
        dex
@t:     stx sq_x
        lda #0
        sec
        sbc ab_el
        sta sq_rl,x
        lda #0
        sbc ab_el+1
        sta sq_rh,x
        jsr sq_track
        ldx sq_x
        dex
        bpl @t
        inx
        stx sk_on
@s:     cpx sk_n
        bcs @r
        stx sk_x
        lda sk_tr,x
        sta sq_x
        lda sk_nt,x
        jsr sq_note
        ldx sk_x
        inx
        bne @s
@r:     sec
        rts

sk_note:                        ; the note byte A of the track sq_x
        tay
        bmi @off
        ldx sk_n
        cpx #SK_MAX
        bcs @r
        sta sk_nt,x
        lda sq_x
        sta sk_tr,x
        inc sk_n
@r:     rts
@off:   and #$7F
        ldx sk_n
@f:     dex
        bmi @r
        cmp sk_nt,x
        bne @f
        ldy sk_tr,x
        cpy sq_x
        bne @f
        dec sk_n                ; the last one in its place
        ldy sk_n
        lda sk_nt,y
        sta sk_nt,x
        lda sk_tr,y
        sta sk_tr,x
        rts

; CHORD: the notes held (the phrase's too), three or more, by their name;
; HOLD: is it the one wanted? Seen CS_STILL frames after the last change

CS_STILL = 5
it_chord:
        sta c_row
        lda #1
        sta c_on
        rts

chord_show:
        lda c_on
        ora hold_on
        beq @r
        lda map_on
        bne @r
        sta cs_me
        jsr crd_clear
        php
        sei
        ldx #NPK-1              ; the keys held, all of them: a fourth note on
:       lda pk_note,x           ;  one SID takes a voice from another
        bmi :+
        inc cs_me
        jsr crd_add
:       dex
        bpl :--
        lda fl+FL_ARP
        bne @all
        ldx nvoices             ; and the phrase's
@v:     dex
        bmi @all
        lda v_state,x
        cmp #1
        bne @v
        lda v_lay,x
        bne @v
        lda v_key,x
        jsr crd_add
        lda v_ch,x
        bne @v
        inc cs_me               ; (one of them the user's)
        bne @v
@all:   plp
        lda crd_low
        cmp cs_low
        bne @new
        lda crd_m
        cmp cs_m
        bne @new
        lda crd_m+1
        cmp cs_m+1
        bne @new
        lda cs_cnt
        cmp #CS_STILL
        bcs @r
        inc cs_cnt
        cmp #CS_STILL-1
        beq @see
@r:     rts
@new:   lda crd_low
        sta cs_low
        lda crd_m
        sta cs_m
        lda crd_m+1
        sta cs_m+1
        lda #0
        sta cs_cnt
        rts
@see:   jsr crd_find
        ror cs_no               ; bit 7: it has no name
        lda crd_n
        cmp #3
        bcc @r
        jsr cs_name
        lda c_on
        beq :+
        jsr cs_draw
:       lda hold_on
        beq @r
        lda cs_me
        beq @r
        bit cs_no
        bmi @no
        lda crd_type
        cmp hd_type
        bne @no
        lda crd_root
        cmp hd_root
        bne @no
        lda hd_n                ; HOLD C/E: the lowest note too (bits 4-7:
        lsr a                   ;  1-12, C 1; 0: any)
        lsr a
        lsr a
        lsr a
        beq :+
        sbc #0                  ; (carry clear: one less)
        cmp crd_bass
        bne @no
:       jmp is_right
@no:    lda hd_n                 ; (not all fingers down yet?)
        and #$0F
        cmp crd_n
        beq :+
        bcs @r
:
        lda #<txt_nochord
        ldy #>txt_nochord
        bit cs_no
        bmi :+
        lda #<cs_that
        ldy #>cs_that
:       jmp wrong_a

; cs_name: the name into cs_nm: "Cm", "C/E", "?"
cs_name:
        ldy #0
        bit cs_no
        bpl :+
        lda #fbyte '?'
        jsr @put
        bne @end
:       ldx crd_root
        jsr @note
        ldx crd_type
        lda crd_txt_lo,x
        sta cp
        lda crd_txt_hi,x
        sta cp+1
        sty cs_y
        ldy #0
:       lda (cp),y
        beq :+
        sty cs_z
        ldy cs_y
        jsr @put
        sty cs_y
        ldy cs_z
        iny
        bne :-
:       ldy cs_y
        ldx crd_bass
        cpx crd_root
        beq @end
        lda #fbyte '/'
        jsr @put
        jsr @note
@end:   lda #0
@put:   sta cs_nm,y
        iny
        rts
@note:  lda sm_nam,x
        jsr @put
        lda sm_blk,x
        beq :+
        lda #fbyte '#'
        jsr @put
:       rts

; cs_draw: the name, then its notes from the root up
cs_draw:
        ldx c_row
        jsr blank_row
        ldx c_row
        ldy #2
        jsr at
        lda #COL_ON
        sta pcol
        lda #CH_BLOCK
        jsr putc
        lda #<cs_nm
        ldy #>cs_nm
        jsr puts
        lda #CH_BLOCK
        jsr putc
        lda #COL_PAPER
        sta pcol
        lda crd_m
        sta cs_t
        lda crd_m+1
        sta cs_t+1
        ldx crd_root
        lda #12
        sta cs_y
@n:     lsr cs_t+1
        ror cs_t
        bcc @x
        inc cx
        inc cx
        lda sm_nam,x
        jsr putc
        lda sm_blk,x
        beq @x
        lda #fbyte '#'
        jsr putc
@x:     inx
        cpx #12
        bcc :+
        ldx #0
:       dec cs_y
        bne @n
        rts

        .include "chordname.inc"
        .segment "CODE"

; ---------------------------------------------------------------------------
; RECORD: the user's notes kept, RC_MAX at most: each with the frames to
; the next (rc_d) and it sounded (rc_l); kept from card to card. MINE:
; played again, or changed

        .segment "HICODE"

op_record:
        jsr sq_stop
        jsr sh_reset
        sta rc_n
        lda #1                  ; armed: the first note starts it
        sta rc_st
        lda #<txt_rec
        ldy #>txt_rec
        jmp msg

rc_down:                        ; the note nr_a begins
        ldx rc_n
        lda rc_st
        cmp #2
        bne @first
        lda rc_t                ; the one before: its time
        sta rc_d-1,x
        ldy rc_held
        beq :+
        sta rc_l-1,x
:       cpx #RC_MAX
        bcs rc_done
@first: lda #2
        sta rc_st
        sta rc_held
        lda nr_a
        sta rc_nt,x
        lda #25                 ; (should the card be left in the middle)
        sta rc_d,x
        sta rc_l,x
        lda #0
        sta rc_t
        inc rc_n
        rts

rc_up:  pha                     ; the note A ends (kept)
        ldx rc_n
        ldy rc_held
        beq @r
        cmp rc_nt-1,x
        bne @r
        lda rc_t
        sta rc_l-1,x
        sta rc_d-1,x            ; (the last's time, if it is)
        lda #0
        sta rc_held
        cpx #RC_MAX
        bcc @r
        jsr rc_done
@r:     pla
        rts

rc_step:                        ; once a frame
        lda rc_st
        cmp #2
        bne :++
        inc rc_t
        bne :+
        dec rc_t
:       lda rc_held
        bne :+
        lda rc_t
        cmp #RC_END
        bcs rc_done
:       rts
rc_done:
        lda #0
        sta rc_st
        lda #<txt_kept
        ldy #>txt_kept
        jmp msg

op_mine:
        jsr sc_byte
        sta mo_op
        jsr sc_byte
        sta mo_k
mo_go:  ldx rc_n
        beq @none
        lda rc_st               ; still going on: that is it, then
        beq :+
        lda #0
        sta rc_st
        lda rc_held
        beq :+
        lda rc_t
        sta rc_l-1,x
        sta rc_d-1,x
:       jsr sq_stop
        lda mo_op               ; as it was: the picture anew; else beside
        bne :+
        jsr sh_reset
:       lda #0
        sta mo_i
        sta mo_cur
        sta mo_sc
        ldx #11                 ; a scale?
:       lda deg,x
        ora mo_sc
        sta mo_sc
        dex
        bpl :-
        lda #$FE                ; (SPACE: again)
        sta last_ph
        lda #1
        sta mo_w
        sta mo_on
        rts
@none:  lda #0
        sta sc_on
        lda #<txt_norec
        ldy #>txt_norec
        jmp msg

mo_stop:
        lda #0
        sta mo_on
mo_off: lda mo_cur
        beq :+
        ldx #0
        stx mo_cur
        jmp note_up
:       rts

mo_step:                        ; once a frame
        lda mo_on
        beq @r
        lda mo_cur
        beq :+
        dec mo_g
        bne :+
        jsr mo_off
:       dec mo_w
        bne @r
        ldx mo_i
        cpx rc_n
        bcs mo_stop
        inc mo_i
        lda mo_op
        cmp #MO_BACK
        bne :+
        lda rc_n                ; from the end
        sec
        sbc mo_i
        tax
:       lda rc_l,x
        jsr mo_time
        sta mo_g
        lda rc_d,x
        jsr mo_time
        sta mo_w
        lda rc_nt,x
        jsr mo_note
        pha
        jsr mo_off
        pla
        sta mo_cur
        jmp note_down
@r:     rts

mo_time:                        ; the frames A, SLOW twice, FAST half
        ldy mo_op
        cpy #MO_SLOW
        bne :+
        asl a
        bcc @r
        lda #$FF
        rts
:       cpy #MO_FAST
        bne @r
        lsr a
@r:     cmp #1                  ; (one at least)
        bcs :+
        lda #1
:       rts

MO_BACK = 1
MO_INV  = 2
MO_STEP = 3
MO_SLOW = 4
MO_FAST = 5
; mo_note: the note A as mo_op makes it: so many steps of the scale (none:
; semitones) up or down; turned over: as far below the first as it was above
mo_note:
        sta wk_a
        lda mo_k
        sta wk_c
        lda mo_op
        cmp #MO_STEP
        beq mo_walk
        cmp #MO_INV
        beq :+
        lda wk_a
        rts
:       lda rc_nt               ; the steps from the note to the first
        sta wk_b
        lda #0
        sta wk_c
@c:     lda wk_a
        cmp wk_b
        beq mo_walk             ; (wk_a the first now, as far again)
        bcs @dn
        inc wk_a
        jsr in_sc
        beq @c
        inc wk_c
        jmp @c
@dn:    dec wk_a
        jsr in_sc
        beq @c
        dec wk_c
        jmp @c
mo_walk:                        ; wk_a moved by wk_c steps
        lda wk_c
        beq @end
        bmi @dn
        inc wk_a
        jsr in_sc
        beq mo_walk
        dec wk_c
        jmp mo_walk
@dn:    dec wk_a
        jsr in_sc
        beq mo_walk
        inc wk_c
        jmp mo_walk
@end:   lda wk_a                ; (within C-2 to B-6)
:       cmp #36
        bcs :+
        adc #12
        bcc :-
:       cmp #96
        bcc :+
        sbc #12
        bcs :-
:       rts
in_sc:  lda mo_sc               ; Z clear: wk_a is in the scale (X kept)
        beq @all
        lda wk_a
:       sec
        sbc #12
        bcs :-
        adc #12
        tay
        lda deg,y
        rts
@all:   lda #1
        rts

; ---------------------------------------------------------------------------
; SHAPE: the notes as they come, left to right, high and low: a row two
; semitones, the first in the middle; the user's and the first track's

it_shape:
        sta sh_row
        lda #1
        sta sh_on
        sta sh_clr
        rts

sh_reset:                       ; from the left again; A = 0
        lda #1
        sta sh_clr
        lda #0
        sta sh_n
        rts

shape_show:
        lda sh_on
        jeq @r
        lda map_on
        jne @r
        lda sh_clr
        beq @draw
        lda #0
        sta sh_clr
        sta sh_dr
        ldx sh_row
:       stx sh_x
        jsr blank_row
        ldx sh_x
        inx
        txa
        sec
        sbc sh_row
        cmp #SH_ROWS
        bcc :-
@draw:  ldx sh_dr
        cpx sh_n
        bcs @r
        inc sh_dr
        lda sh_nt,x
        sec
        sbc sh_nt
        clc
        adc #SH_ROWS            ; its half rows up from the bottom
        bpl :+
        lda #0
:       cmp #2*SH_ROWS
        bcc :+
        lda #2*SH_ROWS-1
:       lsr a
        eor #$FF
        sec
        adc #SH_ROWS-1
        clc
        adc sh_row
        pha
        txa
        asl a
        adc #4
        tay
        lda sh_nt,x
        pha
        lda #COL_SEL
        sta pcol
        pla
:       sec
        sbc #12
        bcs :-
        adc #12
        sta sh_x
        pla
        tax
        jsr at
        ldx sh_x
        lda sm_nam,x
        jsr putc
        ldx sh_x
        lda sm_blk,x
        beq @draw
        lda #fbyte '#'
        jsr putc
        jmp @draw
@r:     rts

; ---------------------------------------------------------------------------
; The map: the cards by name, those done ticked; two columns past 21

        .segment "HICODE"

k_map:  lda have
        beq @r
        lda #0
        sta ls_on
        lda #1
        sta map_on
        lda cur
        sta map_s
        jsr map_draw
@r:     rts

map_draw:
        jsr clear_rows
        ldx #HEAD_ROW
        ldy #1
        jsr at
        lda #COL_SEL
        sta pcol
        lda #<txt_map
        ldy #>txt_map
        jsr puts
        ldx #0
@c:     stx map_i
        cpx STK+H_CARDS
        bcs @r
        jsr map_at
        jsr at
        ldx map_i
        lda #COL_PAPER
        cpx map_s
        bne :+
        lda #COL_SEL
:       sta pcol
        jsr card_at
        ldy #C_FLAGS            ; a question: ticked when right; another
        lda (cp),y              ;  card when seen
        lsr a
        lda #CS_SEEN
        bcc :+
        lda #CS_RIGHT
:       and ct_st,x
        beq :+
        lda #CH_CHECK
        .byte $2C
:       lda #CH_BLOCK
        jsr putc
        inx
        txa
        jsr put_2r
        lda #CH_BLOCK
        jsr putc
        ldy #C_TITLE
@t:     lda (cp),y
        beq @nx
        jsr putc
        iny
        lda STK+H_CARDS         ; (two columns: 15 characters)
        cmp #C_ROWS+1
        bcc @t
        cpy #C_TITLE+15
        bcc @t
@nx:    ldx map_i
        inx
        bne @c
@r:     rts

map_at: ldy #1                  ; X the card -> its row X, its column Y
        cpx #C_ROWS
        bcc :+
        txa
        sbc #C_ROWS
        tax
        ldy #21
:       inx
        inx
        rts

map_key:
        ldx ls_on
        beq :+
        jmp ls_key
:       cmp #KEY_F5
        bne :+
        jmp k_list
:
        cmp #KEY_RETURN
        beq @go
        cmp #KEY_DOWN
        beq @dn
        cmp #KEY_UP
        beq @up
        cmp #KEY_RIGHT
        beq @rt
        cmp #KEY_LEFT
        beq @lf
        cmp #KEY_HOME
        beq @hm
        cmp #KEY_CLOSE
        beq @q
        cmp #KEY_CBM_Q
        beq @q
        cmp #KEY_F3
        beq @x
        cmp #KEY_STOP
        beq @x
        rts
@q:     jmp quit
@go:    lda #0
        sta map_on
        lda map_s
        jmp go_card
@x:     lda #0                  ; closed: the card as it was
        sta map_on
        jmp draw_card
@hm:    ldx #0
        beq @set
@dn:    ldx map_s
        inx
        bne @set
@up:    ldx map_s
        dex
        jmp @set
@rt:    lda map_s
        clc
        adc #C_ROWS
        tax
        bne @set
@lf:    lda map_s
        sec
        sbc #C_ROWS
        tax
@set:   cpx STK+H_CARDS
        bcs @r
        stx map_s
        jmp map_draw
@r:     rts

map_click:
        lda ls_on
        beq :+
        jmp ls_click
:
        ldx #0                  ; the card at the cell clicked: gone to
@c:     stx map_i
        cpx STK+H_CARDS
        bcs @r
        jsr map_at
        cpx mc_row
        bne @n
        lda STK+H_CARDS         ; (one column: the whole row)
        cmp #C_ROWS+1
        bcc @go
        lda mc_col
        cpy #21
        beq :+
        cmp #21
        bcs @n
        bcc @go
:       cmp #21
        bcs @go
@n:     ldx map_i
        inx
        bne @c
@r:     rts
@go:    lda #0
        sta map_on
        lda map_i
        jmp go_card

; ---------------------------------------------------------------------------
; Text

; at: dp, ep = row X, column Y on the screen and the colour RAM; cx 0
; (X, Y kept)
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

; puts_s: the text at A/Y from STK; puts: at A/Y (font codes, 0 at its
; end), at dp + cx, in pcol
puts_s: pha
        tya
        clc
        adc #>STK
        tay
        pla
puts:   sta cp
        sty cp+1
        ldy #0
:       lda (cp),y
        beq :+
        jsr putc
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

blank_row:                      ; the row X blank (paper)
        ldy #0
        jsr at
        ldy #39
:       lda #CH_BLOCK
        sta (dp),y
        lda #COL_PAPER
        sta (ep),y
        dey
        bpl :-
        rts

; put_dig: the digit A; put_dec: A in decimal; put_2r: in two columns
put_dig:
        ora #CH_0
        jmp putc
put_2r: cmp #10
        bcs put_dec
        pha
        lda #CH_BLOCK
        jsr putc
        pla
put_dec:
        sta num
        lda #0
        sta num+1
; put_num: num (16 bits) in decimal, A = the digits after a point (0, 1)
put_num:
        sta pn_pt
        txa
        pha
        lda #0
        sta pn_z
        ldx #4
@d:     lda #0
        sta pn_d
@s:     lda num                 ; how many times 10^X
        sec
        sbc p10_lo,x
        tay
        lda num+1
        sbc p10_hi,x
        bcc @put
        sta num+1
        sty num
        inc pn_d
        bne @s
@put:   lda pn_d
        bne @yes
        cpx pn_pt               ; (the digit before the point, the last:
        beq @yes                ;  shown when 0 too)
        ldy pn_z
        beq @nx
@yes:   inc pn_z
        cpx #0
        bne :+
        ldy pn_pt
        beq :+
        pha
        lda #CH_DOT
        jsr putc
        pla
:       jsr put_dig
@nx:    dex
        bpl @d
        pla
        tax
        rts

; msg: the text at A/Y on the status line (yellow), msg_c in the colour
; X, up to 38 characters; msg_none: the line blank
msg:    ldx #COL_EDIT
msg_c:  stx bcol
        pha
        tya
        pha
        jsr msg_none
        ldx #STA_ROW
        ldy #1
        jsr at
        lda bcol
        sta pcol
        pla
        tay
        pla
        jmp puts
msg_none:
        ldx #STA_ROW
        jmp blank_row

; msg_drv: the text at A/Y, then the drive's answer (stbuf)
msg_drv:
        jsr msg
        ldx #0
:       cpx stlen
        bcs :+
        lda cx
        cmp #38
        bcs :+
        lda stbuf,x
        jsr scr_rev
        jsr putc
        inx
        bne :-
:       rts

scr_rev:                        ; PETSCII (upper case) -> the font's code
        cmp #$40
        bcc :+
        and #$3F
:       ora #$80
        rts

; ---------------------------------------------------------------------------
; Files

; k_open: another stack from the chooser
k_open: lda map_on              ; (over the map: closed)
        beq :+
        lda #0
        sta map_on
:       jsr sound_off
        jsr irq_off
        lda drive
        sta ch_drive
        jsr chooser             ; carry set: cancelled
        php
        lda #COL_INK
        sta VIC_BG0
        lda #0
        sta VIC_SPREN
        jsr irq_on
        lda frame
:       cmp frame
        beq :-
        jsr mouse_init
        lda #0
        sta mb_prev
        sta quiet
        plp
        bcs @back
        ldx ch_olen
        beq @back
        cpx #NAME_MAX+1
        bcs @back
        stx flen
:       lda ch_out-1,x
        sta fname-1,x
        dex
        bne :-
        lda ch_drive
        sta drive
        lda #0                  ; (a folder may be another one: read again)
        sta ls_drv
        jsr draw_screen
        jmp stk_open
@back:  lda have                ; (no stack: nothing to stay for)
        bne :+
        jmp quit
:       jmp draw_screen

; sound_off: the phrase, every voice stopped, and no engine (quiet)
sound_off:
        jsr sq_stop
        lda #0
        sta sc_on
        sei
        lda #1
        sta quiet
        jsr gates_off
        cli
        ldx #NPK-1
        lda #$FF
:       sta pk_note,x
        dex
        bpl :-
        sta mnote
        rts

HM_NOCODE = 1                   ; (HOME's names only)
        .include "home.inc"
        .include "cardscore.inc"

; stk_open: the stack fname on drive: its header looked at, then loaded
; whole at STK, its first card opened. Carry set: not opened, said on the
; status line (the stack there was stays unless the load itself failed)
stk_open:
        jsr sound_off
        lda #<txt_reading
        ldy #>txt_reading
        jsr msg
        lda VIC_SPREN           ; (the sprites off for the disk)
        pha
        lda #0
        sta VIC_SPREN
        lda SF_TURBO            ; (the disk at 1 MHz; no U64: nothing)
        pha
        lda #0
        sta SF_TURBO
        jsr @open
        ldx #0
        bcc :+
        inx
:       pla
        sta SF_TURBO
        pla
        sta VIC_SPREN
        txa
        lsr a
        lda #0
        bcs @x
        lda #1
        sta have
        ldx #MAX_CARDS-1        ; nothing seen, nothing answered
        lda #0
:       sta ct_st,x
        dex
        bpl :-
        sta lib_l               ; (no layers, no chains)
        sta lib_c
        lda STK+H_TINS
        sta p_ins
        lda STK+H_TINS+1
        clc
        adc #>STK
        sta p_ins+1
        lda STK+H_TWAVE
        sta p_waves
        lda STK+H_TWAVE+1
        clc
        adc #>STK
        sta p_waves+1
        sei                     ; (the voices: none on the old instruments)
        jsr voices_reset
        lda #0
        sta quiet
        cli
        jsr draw_title
        jsr sv_open
        lda #0
        jsr go_card
        clc
        rts
@x:     sta quiet
        rts

@open:  lda #0                  ; the command channel
        jsr SETNAM
        jsr cmd_open
        jcs @drv
        jsr set_name            ; its first bytes
        lda #LF_FILE
        ldx drive
        ldy #LF_FILE
        jsr SETLFS
        jsr OPEN
        bcs @bad
        jsr read_status
        bcs @bad
        ldx #LF_FILE
        jsr CHKIN
        ldy #0
:       sty st_y
        jsr CHRIN
        ldy st_y
        sta head,y
        iny
        cpy #H_LEN+2
        bcc :-
        jsr READST
        pha
        jsr @close
        pla
        bne @not                ; (shorter than a header)
        ldx #5                  ; the load address, "CRD", the version
:       lda head,x
        cmp head_ok,x
        bne @not
        dex
        bpl :-
        lda head+2+H_SIZE       ; its size: no more than fits
        cmp #<(STK_END-STK+1)
        lda head+2+H_SIZE+1
        sbc #>(STK_END-STK+1)
        bcs @not
        lda head+2+H_CARDS
        beq @not
        cmp #MAX_CARDS+1
        bcs @not
        lda #0                  ; loaded (where: ours to say)
        sta have
        sta MSGFLG              ; (no LOADING)
        jsr set_name
        lda #LF_FILE
        ldx drive
        ldy #0
        jsr SETLFS
        lda #0
        ldx #<STK
        ldy #>STK
        jsr LOAD
        bcs @ldbad
        cpx STK+H_SIZE          ; (its end where the header says)
        bne @ldbad
        tya
        sec
        sbc #>STK
        cmp STK+H_SIZE+1
        bne @ldbad
        clc
        rts
@bad:   jsr @close
@drv:   lda #<txt_none
        ldy #>txt_none
        jsr msg_drv
        sec
        rts
@not:   lda #<txt_nostk
        ldy #>txt_nostk
        jsr msg
        sec
        rts
@ldbad: jsr clear_rows          ; (what is there now is no stack)
        lda #0
        sta bt_n
        sta p_on
        sta n_on
        sta c_on
        sta sh_on
        sta rc_n
        lda #$FF
        sta last_ph
        lda #<txt_cut
        ldy #>txt_cut
        jsr msg
        sec
        rts
@close: jsr CLRCHN
        lda #LF_FILE
        jsr CLOSE
        jmp cmd_close
head_ok: .byte <STK_LD, >STK_LD, "CRD", STK_VER

; set_name: "0:NAME" (a name with a colon as it is) for OPEN and LOAD
set_name:
        ldx #0
        ldy #0
:       lda fname,y
        cmp #':'
        beq @name
        iny
        cpy flen
        bcc :-
        lda #'0'
        sta cmdbuf
        lda #':'
        sta cmdbuf+1
        ldx #2
@name:  ldy #0
:       lda fname,y
        sta cmdbuf,x
        inx
        iny
        cpy flen
        bcc :-
        txa
        ldx #<cmdbuf
        ldy #>cmdbuf
        jmp SETNAM

; add_crd: a name typed without a dot: .CRD after it
add_crd:
        ldx flen
:       lda fname-1,x
        cmp #'.'
        beq @r
        dex
        bne :-
        ldy flen
        cpy #NAME_MAX+1-4
        bcs @r
:       lda txt_crd,x
        sta fname,y
        iny
        inx
        cpx #4
        bcc :-
        sty flen
@r:     rts

; take_args: the command line: ["]NAME["] [,T] [/Dn] -> fname, flen (0:
; none), adrive (0: none) (READ's)
take_args:
        lda BUF                 ; run from BASIC: none
        bmi @r0
        ldy COUNT               ; (started as the shell, after XDOS64:
        beq :+                  ;  COUNT is inside "//:CARDS.R64")
        lda BUF-1,y
        cmp #' '
        beq :+
        lda BUF,y
        beq @r0
        cmp #' '
        bne @r0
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
@r0:    rts
@plain: lda BUF,y               ; NAME up to a space, a comma, /D
        beq @got
        cmp #' '
        beq @got
        cmp #','
        beq @got
        cpx #0
        bne :+
        cmp #'/'
        beq @got
:       jsr @add
        iny
        bne @plain
@got:   stx flen
@sl:    lda BUF,y               ; then /Dn the drive
        beq @r0
        iny
        cmp #'/'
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

; cmd_open: channel 15 opened (the name set before); carry set: no drive
; (READ's, as cmd_close, read_status)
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

; read_status: the drive's status line into stbuf; carry set when it is
; an error (20 or more; no drive)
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
        lda stbuf               ; "nn,...": 20 or more
        cmp #'2'
        rts
nodev:  jsr cmd_close
        ldx #txt_nodrive_len-1
:       lda txt_nodrive,x
        sta stbuf,x
        dex
        bpl :-
        lda #txt_nodrive_len
        sta stlen
        sec
        rts

; ch_mask: (the chooser) carry set hides the entry just read: a file that
; is no .CRD (folders and disk images kept, as CHOOSE's)
ch_mask:
        lda ch_sel              ; (ch_enterable looks at ch_sel)
        pha
        lda ch_n
        sta ch_sel
        jsr ch_enterable        ; (and ch_p, ch_len: its name)
        pla
        sta ch_sel
        bcc @r
        lda ch_len
        sec
        sbc #4
        bcc @no
        tay
        ldx #0
:       lda (ch_p),y
        cmp txt_crd,x
        bne @no
        iny
        inx
        cpx #4
        bcc :-
        clc
@r:     rts
@no:    sec
        rts

; ---------------------------------------------------------------------------
; The shared parts

PORTS_JOY = 1                   ; joy_keys: fire is RETURN
PORTS_IRQ = 1                   ; the pointer moved by the IRQ
PORTS_IRQ_HI = 2                ;  (its code in HICODE)
PORTS_BUSY = 1                  ; the busy cloud while the chooser reads
PTR_SPR = 0                     ; the pointer in front of the lights
        .segment "CODE"
        .include "ports.inc"
        .segment "HICODE"
        .include "prefs.inc"
QUIT_HOOK  = 1                  ; (quit_hook: the SIDs)
QUIT_ZP_AT = zt
QUIT_ZP_N  = 4
APP_QUITFX = STK                ; the TV off on quitting: 6 pages lent (the
APP_INIT_HI = 1                 ;  stack, dead by then)
        .include "app.inc"
        .segment "HICODE"
CH_KEEP = 1                     ; (0.85) opened again where it was
CH_STAY = 1                     ; the drive left in the file's directory
CH_MASK = 1
        .include "chooser.inc"
.ifdef FEEDBACK                 ; the feedback line (common/feedback.inc)
.define FB_ID "CARDS V", CARDS_VERSION
        .segment "HICODE"
        .include "feedback.inc"
.endif
        .assert __BSS_RUN__ + __BSS_SIZE__ <= STK, lderror, "the variables run into the stack"
        .assert __BSS_RUN__ + (>__BSS_SIZE__+1)*256 <= STK+$1000, lderror, "start clears too much"

; ---------------------------------------------------------------------------
; Tables and texts (fcode: the font's codes; 0 at the end)

        .segment "RODATA"
; the piano's keys in the keyboard matrix (column x 8 + row): Z S X D C V
; G B H N J M , L . ; / (C to E above), then Q 2 W 3 E R 5 T 6 Y 7 U I 9
; O 0 P; their semitones (KLANG's)
pk_place:
        .byte 12, 13, 23, 18, 20, 31, 26, 28, 29, 39, 34, 36
        .byte 47, 42, 44, 50, 55
        .byte 62, 59, 9, 8, 14, 17, 16, 22, 19, 25, 24, 30, 33
        .byte 32, 38, 35, 41
        .assert * - pk_place = NPK, error, "pk_place: NPK keys"
pk_semi:
        .byte 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16
        .byte 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28
        .assert * - pk_semi = NPK, error, "pk_semi: NPK keys"
; the 17 white keys: their semitones, 1: a black key after it
wh_semi: .byte 0, 2, 4, 5, 7, 9, 11, 12, 14, 16, 17, 19, 21, 23, 24, 26, 28
wh_blk:  .byte 1, 1, 0, 1, 1, 1, 0,  1,  1,  0,  1,  1,  1,  0,  1,  1,  0
; the 29 keys: the white key at or before each, 1: black, its name's
; letter, its key's letter and place (from C-4 up the upper row's)
sm_wh:  .byte 0, 0, 1, 1, 2, 3, 3, 4, 4, 5, 5, 6
        .byte 7, 7, 8, 8, 9, 10, 10, 11, 11, 12, 12, 13, 14, 14, 15, 15, 16
sm_blk: .byte 0, 1, 0, 1, 0, 0, 1, 0, 1, 0, 1, 0
        .byte 0, 1, 0, 1, 0, 0, 1, 0, 1, 0, 1, 0, 0, 1, 0, 1, 0
sm_nam: fcode "CCDDEFFGGAAB"
        fcode "CCDDEFFGGAABCCDDE"
sm_cap: fcode "ZSXDCVGBHNJM"
        fcode "Q2W3ER5T6Y7UI9O0P"
sm_pk:  .byte 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11
        .byte 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28, 29, 30, 31, 32, 33
        .assert * - sm_pk = PK_N, error, "sm_pk: PK_N keys"

txt_title:   fcode "CARDS  V", CARDS_VERSION, "  "
             .byte 0
ch_t_title:  .byte "CARDS  V", CARDS_VERSION, " OPEN A STACK", 0
txt_bar:     .byte "{", KEY_LEFT, CH_LEFT, "}"
             .byte $20, "{", KEY_RIGHT, CH_RIGHT, "}"
             fcode " NEXT"
             .byte $20, "{", KEY_F3
             fcode "F3"
             .byte "}"
             fcode " MAP"
             .byte $20, "{", KEY_F5
             fcode "F5"
             .byte "}"
             fcode " LIST"
             .byte $20, "{", KEY_HOME
             fcode "HOME"
             .byte "}"
             .byte $20, "{", $20
             fcode "SPACE"
             .byte "}"
             fcode " AGAIN"
             .byte 0
txt_of:      fcode " OF "
             .byte 0
txt_map:     fcode " THE CARDS "
             .byte 0
txt_right:   fcode "Right!"
             .byte 0
txt_wrong:   fcode "Not that one. SPACE: hear it again"
             .byte 0
txt_low:     fcode "Too low: go up"
             .byte 0
txt_high:    fcode "Too high: go down"
             .byte 0
txt_soon:    fcode "Tap "
tap_d1:      fcode "2 came too soon. Tap it again"
             .byte 0
txt_late:    fcode "Tap "
tap_d2:      fcode "2 came too late. Tap it again"
             .byte 0
txt_slow:    fcode "Tap again from the start"
             .byte 0
txt_hz:      fcode " HZ"
             .byte 0
txt_sid:     fcode "   FOR THE SID "
             .byte 0
txt_semi:    fcode " SEMITONE"
             .byte 0
txt_up:      fcode " UP"
             .byte 0
txt_down:    fcode " DOWN"
             .byte 0
txt_ratio:   fcode ", ABOUT "
             .byte 0
iv1:         fcode "MINOR SECOND"
             .byte 0
iv2:         fcode "MAJOR SECOND"
             .byte 0
iv3:         fcode "MINOR THIRD"
             .byte 0
iv4:         fcode "MAJOR THIRD"
             .byte 0
iv5:         fcode "FOURTH"
             .byte 0
iv6:         fcode "TRITONE"
             .byte 0
iv7:         fcode "FIFTH"
             .byte 0
iv8:         fcode "MINOR SIXTH"
             .byte 0
iv9:         fcode "MAJOR SIXTH"
             .byte 0
iv10:        fcode "MINOR SEVENTH"
             .byte 0
iv11:        fcode "MAJOR SEVENTH"
             .byte 0
iv12:        fcode "OCTAVE"
             .byte 0
txt_rec:     fcode "Play up to 8 notes, then wait a little"
             .byte 0
txt_kept:    fcode "Kept. It is yours on every card"
             .byte 0
txt_norec:   fcode "Nothing kept yet: record it first"
             .byte 0
txt_nochord: fcode "That one has no name here"
             .byte 0
cs_that:     fcode "That is "
cs_nm:       .res 16             ; (cs_name)
txt_same:    fcode "THE SAME NOTE"
             .byte 0
txt_reading: fcode "READING"
             .byte 0
txt_none:    fcode "NOT OPENED: "
             .byte 0
txt_nostk:   fcode "NOT A STACK FOR THIS CARDS"
             .byte 0
txt_cut:     fcode "NOT READ TO ITS END"
             .byte 0
txt_nodrive: .byte "NO DRIVE"
txt_nodrive_len = * - txt_nodrive
txt_crd:     .byte ".CRD"

p10_lo: .byte <1, <10, <100, <1000, <10000
p10_hi: .byte >1, >10, >100, >1000, >10000
row_lo: .repeat 25, i
        .byte <(SCREEN + i*40)
        .endrep
row_hi: .repeat 25, i
        .byte >(SCREEN + i*40)
        .endrep

; ---------------------------------------------------------------------------
; The font: chars14_mac at $2000 (cards.cfg), the piano's pieces in its
; spare codes $E0-$E5 (a set bit is paper: in the dark theme the white keys
; are ink, so the pieces the other way round); then the sprites

.if THEME_IS_DARK
PN_X = $FF
.else
PN_X = 0
.endif
.macro piece b, e               ; seven rows b, the last e
        .repeat 7
        .byte (b) ^ PN_X
        .endrep
        .byte (e) ^ PN_X
.endmacro
        .segment "FONT"
font:   .incbin "chars14_mac.bin", 0, $E0*8
        piece $0F, $0F          ; G_BLK_L
        piece $F0, $F0          ; G_BLK_R
        piece $FE, $FE          ; G_LINE
        piece $FF, $00          ; G_END_L
        piece $FE, $00          ; G_END_R
        piece $FF, $FF          ; G_WHITE
        .incbin "chars14_mac.bin", $E6*8, $7C0-$E6*8
        .assert font = $2000, error, "the font must be at $2000"
FONT_MEM = <($10 | ((font >> 10) & $0E))   ; $D018: the screen, the font

        .segment "SPRITES"
        .res 64                 ; the pointer (pointer_shape draws it)
        .repeat 21              ; a black key: 8 x 21
        .byte $FF, 0, 0
        .endrep
        .byte 0
        .repeat 8               ; a white one: beside its letter, below it
        .byte $00, $FE, 0
        .endrep
        .repeat 7
        .byte $FF, $FE, 0
        .endrep
        .res 64-45
st_spr: .res 192                ; the staff's (staff.inc)
        .assert st_spr = ST_SPR, error, "ST_SPR"

        .segment "BSS"
st_here:   .res 1               ; STAFF on the card, 8 x its row, 1: shown
st_rowv:   .res 1
st_vis:    .res 1
st_keep:   .res 1               ; (lights) the sprites that are not its own
st_k:      .res INSTR_NV        ; the notes shown (0: none); READ's
st_rd:     .res 1
rd_lo:     .res 1
rd_n:      .res 1
rd_sh:     .res 1
drive:     .res 1
adrive:    .res 1               ; the drive from /Dn (0: none)
ta_d:      .res 1               ; (take_args)
ta_t:      .res 1
ta_y:      .res 1               ; (tab_at)
ro_y:      .res 1               ; (run_on)
frame:     .res 1               ; frames (the IRQ counts)
ntsc:      .res 1
quiet:     .res 1               ; 1: the IRQ plays nothing
have:      .res 1               ; 1: a stack is there
fname:     .res NAME_MAX+4
flen:      .res 1
cmdbuf:    .res NAME_MAX+6
head:      .res H_LEN+2         ; (stk_open: the file's first bytes)
stbuf:     .res 40
stlen:     .res 1
st_y:      .res 1
cur:       .res 1               ; the card
bk:        .res 1               ;  1 + its background (0: none)
shown:     .res 1               ;  the groups shown (bits; bit 0 always)
ct_st:     .res MAX_CARDS       ; each card's state (CS_...)
fl:        .res NFLAG
bt_n:      .res 1               ; the buttons
bt_row:    .res MAX_BTN
bt_col:    .res MAX_BTN
bt_end:    .res MAX_BTN
bt_code:   .res MAX_BTN
bt_lo:     .res MAX_BTN
bt_hi:     .res MAX_BTN
foc:       .res 1               ;  the key of the one chosen (0: none)
bi:        .res 1
bcol:      .res 1
bar_key:   .res 40
key:       .res 1
sc_on:     .res 1               ; the script: running,
sc_wt:     .res 1               ;  waiting (tenths; $80 the phrase)
sc_fr:     .res 1
sc_n:      .res 1
sc_c:      .res 1
sc_jmp:    .res 3               ; (3: the vector never on a page's last byte)
want:      .res 1               ; WANT: the note, 1: waiting for it
want_on:   .res 1
tp_on:     .res 1               ; TAP: 1: taps wanted
tp_n:      .res 1               ;  the times between them, their units
tp_e:      .res 1               ;  in all, each
tp_u:      .res TAP_MAX
tp_i:      .res 1               ;  the taps so far, the last's frame,
tp_last:   .res 1               ;  the frames between
tp_d:      .res TAP_MAX
tp_prev:   .res 1               ;  SPACE held; a tap sounding
tp_snd:    .res 1
tp_all:    .res 2               ;  judged: U, U / 2, the products
tp_h:      .res 2
tp_m:      .res 2
tp_p:      .res 2
tp_q:      .res 2
tp_a:      .res 1
jd_n:      .res 1
jd_w:      .res 1
ask_ph:    .res 1               ; the phrase asked, the last one played
SK_MAX = 8
ab_on:     .res 1               ; AB: going; the two, their ticks, those gone
ab_p:      .res 2
ab_len:    .res 2
ab_el:     .res 2
ab_cur:    .res 1               ;  the one sounding (FL_B)
sk_on:     .res 1               ;  (ab_seek) bit 7: no sound; the notes held
sk_n:      .res 1
sk_x:      .res 1
sk_nt:     .res SK_MAX
sk_tr:     .res SK_MAX
last_ph:   .res 1
trans:     .res 1               ; KEY
seed:      .res 1
rn_n:      .res 1
sq_on:     .res 1               ; the phrase: its tracks still playing
sq_n:      .res 1
sq_inc:    .res 2               ;  ticks a frame (8.8), the part so far
sq_acc:    .res 1
sq_t:      .res 1
sq_x:      .res 1
sq_tr:     .res 1
sq_lo:     .res NTRK            ;  a track's next byte (high 0: ended),
sq_hi:     .res NTRK
sq_rl:     .res NTRK            ;  its wait (signed), 1: a note after it,
sq_rh:     .res NTRK
sq_pend:   .res NTRK
sq_prog:   .res NTRK            ;  its instrument
chan:      .res 1               ; (instr.inc)
d1:        .res 1
p_waves:   .res 2
p_ins:     .res 2
mat:       .res 8               ; the keyboard matrix (kscan)
jfree:     .res 1
pk_note:   .res NPK             ; each key's note sounding ($FF: none)
pk_off:    .res NPK             ; 1: a button's key
pk_i:      .res 1
pk_ok:     .res 1
mnote:     .res 1               ; the mouse's note ($FF: none)
mb_prev:   .res 1               ; the left button last frame
mb_pn:     .res 1               ;  1: pressed on the piano's card
mk_r:      .res 1
mk_h:      .res 1
mk_x:      .res 1
p_on:      .res 1               ; a piano on the card, its first row
p_row:     .res 1
marks:     .res PK_N            ; 1: a key MARK chose
deg:       .res 12              ; SCALE: each note's step in it (C ...), 0 none
sc_m:      .res 2
msnd:      .res 1               ; the note the mouse plays
pn_i:      .res 1
pn_c:      .res 1
pn_und:    .res 1               ; the row below it written; and before
pn_was:    .res 1
lt_en:     .res 1               ; (lights)
lt_hi:     .res 1
lt_x:      .res 1
lt_t:      .res 1
c_on:      .res 1               ; CHORD on the card, its row
c_row:     .res 1
cs_m:      .res 2               ;  the notes last seen, the lowest,
cs_low:    .res 1
cs_cnt:    .res 1               ;  frames since
cs_me:     .res 1               ;  the user's among them
cs_no:     .res 1               ;  bit 7: no name
cs_y:      .res 1
cs_z:      .res 1
cs_t:      .res 2
hold_on:   .res 1               ; HOLD: a chord wanted
hd_root:   .res 1
hd_type:   .res 1
hd_n:      .res 1               ;  its notes; bits 4-7 its bass + 1, or 0
rc_st:     .res 1               ; RECORD: 1 armed, 2 going on
rc_n:      .res 1               ;  the notes, the time of each to the next,
rc_nt:     .res RC_MAX          ;  how long it sounded
rc_d:      .res RC_MAX
rc_l:      .res RC_MAX
rc_t:      .res 1               ;  frames since the last began
rc_held:   .res 1
mo_on:     .res 1               ; MINE: playing; how, by how many steps
mo_op:     .res 1
mo_k:      .res 1
mo_i:      .res 1               ;  the next note, the frames to it,
mo_w:      .res 1
mo_g:      .res 1               ;  to the end of this one, mo_cur
mo_cur:    .res 1
mo_sc:     .res 1               ;  0: no scale
wk_a:      .res 1
wk_b:      .res 1
wk_c:      .res 1
sh_on:     .res 1               ; SHAPE on the card, its first row
sh_row:    .res 1
sh_clr:    .res 1               ;  to be blanked
sh_n:      .res 1               ;  the notes, those drawn
sh_dr:     .res 1
sh_nt:     .res SH_MAX
sh_x:      .res 1
ec_n:      .res 1               ; ECHO: its notes, the next
ec_i:      .res 1
ec_nt:     .res 8
arp_sp:    .res 2               ; ARP: frames a note, those left
arp_cur:   .res 1               ;  the note sounding (0: none)
arp_lo:    .res 1               ;  the lowest key held, the next
arp_nx:    .res 1
n_on:      .res 1               ; a readout on the card, its row
n_row:     .res 1
nr_a:      .res 1               ; the last note, the one before, how many
nr_b:      .res 1
nr_n:      .res 1
nr_chg:    .res 1
ns_a:      .res 1               ; (note_show)
ns_b:      .res 1
ns_n:      .res 1
ns_d:      .res 1
map_on:    .res 1
map_s:     .res 1
map_i:     .res 1
tx_r:      .res 1               ; (it_text, it_piano)
tx_c:      .res 1
tx_y:      .res 1
tx_col:    .res 1
cx:        .res 1               ; (putc: the column from dp)
pcol:      .res 1
pc_y:      .res 1
num:       .res 2               ; (put_num)
pn_pt:     .res 1
pn_z:      .res 1
pn_d:      .res 1
pc_t:      .res 1               ; (ports.inc)
pc_w:      .res 1
nsid:      .res 1               ; (sidfind.inc)
sf_v:      .res SF_VARS
        instr_vars
        .segment "CODE"
