; ===========================================================================
; menu.inc - KLING's pop-up menus (0.49; part of main.s)
;
; The right button opens a menu at the pointer (common/popup.inc, docs/
; GUI.md's pop-up menus) of what fits the place: on an effect of the list
; (it is chosen, not played) what can be done with it; on an idea, the
; ideas page's actions; on a field (chosen) its value: DEFAULT, AS LOADED,
; RANDOM, COPY, PASTE; anywhere else the files and the rest. SHIFT+RETURN
; opens the chosen effect's (or idea's) menu under it, its first item lit.
; COPY keeps the effect's 12 bytes (clip_row); PASTE on the list puts them
; all into the chosen effect, on a field only that field's. With xdos64
; and an REU (0.81) the shared clipboard too (docs/CLIPBOARD.md): COPY
; puts T, the export's line, and E, the 12 bytes; PASTE takes E from it
; (another KLING's), else clip_row.
; The cells under a menu are kept in filebuf (idle while it is open).
; ===========================================================================

PU_HISEG = 1                    ; (its code in HICODE, its variables in HIBSS)
PU_BUF   = filebuf
        .include "popup.inc"

MN_FX    = 0                    ; the menus (mn_menus, mn_acts)
MN_IDEA  = 1
MN_FLD   = 2
MN_GEN   = 3

        .segment "CODE"

; pu_tick (popup.inc): a frame: the scope, the ports, the pointer
pu_tick:
        lda frame
:       cmp frame
        beq :-
        jsr scope
        jsr mouse_get
        jmp mouse_move

; rmenu: the right button pressed at mc_row, mc_col (mouse_poll)
rmenu:  lda pmode               ; (not while a name is typed)
        bne mn_r
        jsr joy_cancel          ; hex typing stops
        lda arm                 ; picking the next: stops
        cmp #ARM_NEXT
        bne @a
        lda #0
        sta arm
        jsr msg_clear
        jsr draw_slots
@a:     lda #MB_RIGHT
        sta pu_btn
        jsr mn_which
        ldy #$FF
        jsr popup_ptr
        bcc @do
        ldx pu_why              ; a right click outside: a menu there
        cpx #PU_OUT
        bne @k
        ldx in_p1
        txa
        and #MB_RIGHT
        bne @a
        beq mn_r
@k:     jsr mn_key
        jmp mn_r
@do:    jsr mn_act
mn_r:   lda in_p1               ; the buttons as they are: no click now
        and #MB_LEFT|MB_RIGHT
        sta mb_prev
        rts

; k_menu: SHIFT+RETURN: the chosen effect's (idea's) menu under its row
k_menu: jsr joy_cancel
        lda #0
        sta pu_btn
        ldx lmode
        lda sel,x
        sec
        sbc ltop,x              ; (on the list: it is, show_sel)
        adc #LIST_TOP           ; (carry set: the row under it)
        sta pu_r
        lda #4
        sta pu_c
        lda lmode               ; MN_FX or MN_IDEA
        jsr mn_menu
        ldy #0
        jsr popup
        jsr mn_do
        jmp mn_r

; mn_do: after a menu: carry clear, A the item: done; carry set: a key it
; did not use (in A) done as a key
mn_do:  bcc mn_act
mn_key: ldx pu_why
        cpx #PU_KEY
        bne :+
        jmp do_key
:       rts

; mn_which: the menu for mc_row, mc_col -> A/X it, mn_k its kind; an
; effect or an idea there is chosen, a field too
mn_which:
        lda mc_row
        sec
        sbc #LIST_TOP
        cmp #LIST_ROWS
        bcs @f
        ldx mc_col
        cpx #LIST_W
        bcs @f
        ldx lmode               ; a row of the list
        adc ltop,x              ; (carry clear)
        bcs @g
        cmp fx_count,x
        bcs @g
        sta sel,x
        jsr draw_effect
        lda lmode
        bpl mn_menu
@f:     lda mc_row              ; a field
        sec
        sbc #FIELD_TOP
        cmp #NFIELDS
        bcs @g
        ldx mc_col
        cpx #FCOL
        bcc @g
        sta field
        jsr draw_fields
        lda #MN_FLD
        bne mn_menu
@g:     lda #MN_GEN
; mn_menu: A the kind -> A/X its menu
mn_menu:
        sta mn_k
        tax
        lda mn_mlo,x
        pha
        lda mn_mhi,x
        tax
        pla
        rts

; mn_act: A the item of menu mn_k: its routine
mn_act: asl a
        ldx mn_k
        adc mn_alo,x            ; (carry clear)
        sta ptr3
        lda mn_ahi,x
        adc #0
        sta ptr3+1
        ldy #1
        lda (ptr3),y
        pha
        dey
        lda (ptr3),y
        pha
        rts

; COPY: the effect's (idea's) 12 bytes kept
mn_copy:
        jsr sel_row
        ldy #11
:       lda (ptr),y
        sta clip_row,y
        dey
        bpl :-
        sty clip_ok             ; ($FF)
        jsr cl_put              ; the shared clipboard too
        lda #<txt_copied
        ldx #>txt_copied
        jmp msg

; PASTE on the list: all 12 bytes into the chosen effect
mn_paste:
        jsr cl_get
        lda clip_ok
        beq mn_no
        jsr sel_row
        ldy #11
:       lda clip_row,y
        sta (ptr),y
        dey
        bpl :-
        bmi mn_chg

; a field: PASTE (from clip_row), DEFAULT (def_row), AS LOADED, RANDOM
fl_paste:
        jsr cl_get
        lda clip_ok
        beq mn_no
        lda #<clip_row
        ldx #>clip_row
        bne fl_from
fl_def: lda #<def_row
        ldx #>def_row
fl_from:                        ; A/X a row: the field's bits from it
        sta ptr2
        stx ptr2+1
fl_ptr2:
        ldx field
        jsr sel_row
        ldy fld_byte,x
        lda (ptr),y
        eor (ptr2),y
        and fld_mask,x
        eor (ptr),y
        sta (ptr),y
        lda fld_kind,x
        cmp #K_WORD
        bne mn_chg
        iny
        lda (ptr2),y
        sta (ptr),y
mn_chg: jmp changed
mn_no:  rts

fl_orig:
        lda lmode               ; (an effect that was loaded)
        bne mn_no
        lda sel
        cmp orig_count
        bcs mn_no
        jsr orig_addr
        jmp fl_ptr2

fl_rand:                        ; a row of random bytes (in filebuf), as
        ldx #11                 ;  the fields allow
:       jsr rand
        sta filebuf,x
        dex
        bpl :-
        and #3                  ; voice 0-2, or any
        cmp #3
        bne :+
        lda #$FF
:       sta filebuf
        lda #4                  ; one waveform
        jsr pick
        tax
        lda wave_bits,x
        sta filebuf+1
        lda #<$0200             ; a slide of at most $200 a frame
        ldx #>$0200
        jsr pm16
        lda num
        sta filebuf+4
        lda num+1
        sta filebuf+5
        lda filebuf+6           ; a length of 1-255
        bne :+
        inc filebuf+6
:       lda field               ; (not the next in the chain)
        cmp #F_NEXT
        beq mn_no
        lda #<filebuf
        ldx #>filebuf
        jmp fl_from

        .segment "CODE3"        ; (in MAIN, after the driver: HIGH is full)

; a field's bits in its byte (fld_byte; a word: both bytes)
;                VOICE WAVE PITCH SLIDE LENGTH PULSE ATT  DEC  SUST REL  LOOP REGATE NEXT
fld_mask:  .byte $FF,  $FF, $FF,  $FF,  $FF,   $0F,  $F0, $0F, $F0, $0F, $7F, $80,   $FF
; DEFAULT: any voice, triangle, $1C00, no slide, 25 frames, attack 0
; decay 0, sustain 15 release 4, pulse 8, no loop, none next
def_row:   .byte $FF, $10, $00, $1C, $00, $00, 25, $00, $F4, $08, $00, $FF

.macro mitem str
        fcode str
        .byte 0
.endmacro

mn_fx:  .byte 9, 12
        mitem "PLAY"
        mitem "COMPARE"
        mitem "COPY"
        mitem "PASTE"
        mitem "COPY TO..."
        mitem "RENAME..."
        mitem "REVERT"
        mitem "VARY"
        mitem "IDEAS"
mn_idea: .byte 8, 9
        mitem "PLAY"
        mitem "USE"
        mitem "ADD"
        mitem "DELETE"
        mitem "MORE"
        mitem "KIND"
        mitem "CLEAR"
        mitem "EFFECTS"
mn_fld: .byte 5, 11
        mitem "DEFAULT"
        mitem "AS LOADED"
        mitem "RANDOM"
        mitem "COPY"
        mitem "PASTE"
mn_gen: .byte 7, 11
        mitem "LOAD..."
        mitem "SAVE..."
        mitem "EXPORT..."
        mitem "IDEAS"
        mitem "CHAIN"
        mitem "STOP"
        mitem "QUIT"

        .segment "CODE"         ; (the rest in CODE, before the driver)
a_fx:   .word k_play-1, play_orig-1, mn_copy-1, mn_paste-1, k_copy-1
        .word k_rename-1, k_revert-1, k_vary-1, k_ideas-1
a_idea: .word idea_play-1, idea_use-1, idea_add-1, idea_del-1, idea_more-1
        .word idea_kind-1, idea_clear-1, k_ideas-1
a_fld:  .word fl_def-1, fl_orig-1, fl_rand-1, mn_copy-1, fl_paste-1
a_gen:  .word k_load-1, k_save-1, k_export-1, k_ideas-1, k_chain-1
        .word stop_all-1, k_quit-1

mn_mlo: .byte <mn_fx, <mn_idea, <mn_fld, <mn_gen
mn_mhi: .byte >mn_fx, >mn_idea, >mn_fld, >mn_gen
mn_alo: .byte <a_fx, <a_idea, <a_fld, <a_gen
mn_ahi: .byte >a_fx, >a_idea, >a_fld, >a_gen

; cl_put: the chosen effect on the shared clipboard: T, its export line
; (ex_line through cl_cap: lower case letters as PETSCII's upper case),
; then E, its 12 bytes; an idea: E alone. Nothing without xdos64 and an REU
        .segment "CODE3"
cl_put: lda #0
        sta cl_n
        sta cb_blk+CB_N         ; (clip_put's start: an idea has no T)
        sta cb_len+1
        lda IBSOUT              ; CHROUT to cl_cap: effect sel's line (an
        pha                     ;  idea's: made, not used)
        lda IBSOUT+1
        pha
        lda #<cl_cap
        sta IBSOUT
        lda #>cl_cap
        sta IBSOUT+1
        lda sel
        sta li
        jsr ex_line
        pla
        sta IBSOUT+1
        pla
        sta IBSOUT
        jmp cl_pt
        .segment "CHCODE"
cl_pt:  ldx lmode
        bne cl_pe
        lda cl_n
        sta cb_len
        lda #'T'
        ldx #<filebuf
        ldy #>filebuf
        jsr clip_add
cl_pe:  jsr sel_row
        lda #12
        sta cb_len
        lda #'E'
        ldx ptr
        ldy ptr+1
        jsr clip_add
        jmp clip_done

        .segment "BSS2"         ; (EDMEM: HIGH is full)
cl_n:     .res 1                ; cl_cap: the line's bytes
cl_x:     .res 1
        .segment "BSS"
mn_k:     .res 1                ; the menu open (MN_FX ...)
clip_ok:  .res 1                ; COPY: clip_row holds an effect
clip_row: .res 12

        .segment "CODE"
