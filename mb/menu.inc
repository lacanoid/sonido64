; ===========================================================================
; menu.inc - Minibench's file menu (0.69; docs/MINIBENCH.md, The file menu)
;
; The right button on a file, or M on the chosen one, pops up a menu
; (common/popup.inc, docs/GUI.md's pop-up menus) of what can be done with
; it: OPEN (as RETURN), OPEN WITH each other app of the table that claims
; it (its extension, or its CBM type when it is not a PRG), EDIT (txed64),
; BOOT, GET INFO... (the program GETINFO, run with the file as EDIT runs
; txed64). Made from what Bench has in memory (the apps table, the list),
; so it is on the screen in the frame of the press: no disk, no REU. What
; was under it is saved and put back. HICODE; its buffers in the free RAM
; after the font (MN_RAM: the file's images there were copied at start).
; ===========================================================================

        .segment "HICODE"

MN_RAM   = $4600                ; (the effects' buffer below, FX_BUF)
PU_BUF   = MN_RAM               ; popup.inc's saved cells: PU_MAX * 2
PU_MAX   = 255
MN_BUF   = MN_RAM + $200        ; the menu: N, W, the items
PU_ZP    = $57                  ; BASIC's floating point scratch (6 bytes)
PU_HISEG = 1
PU_MODE  = PU_HYBRID
        .include "popup.inc"
        .segment "HICODE"
        .assert MN_RAM >= $4000 && MN_BUF + $100 <= __BSS_RUN__, error, "MN_RAM: not free"

MN_P     = PU_ZP                ; the item being written (before popup)
MN_WITH  = 3                    ; OPEN WITH: at most this many
MN_OPEN  = 0                    ; mn_act: what an item does
MN_EDIT  = 1                    ;  ($80 + an app: OPEN WITH it)
MN_BOOT  = 2
MN_INFO  = 3
MN_MNTA  = 'A'                  ; MOUNT A, B (0.85): an image in the Ultimate's
MN_MNTB  = 'B'                  ;  IEC drive, by the command MOUNT
MN_COL   = 6                    ; M: under the name

; k_menu: M: the menu under the chosen file's row, its first item lit
k_menu:
        jsr mn_at
        ldy #0
        jsr mn_make
        bcc :+
        rts
:
        jsr popup
        jmp mn_do

        .segment "HICODE3"      ; (HICODE and CODE are full)
; mn_at: a menu opened by a key: its place, under the chosen file's row
mn_at:  lda #0
        sta pu_btn
        lda sel
        sec
        sbc top
        cmp #LIST_ROWS
        bcc :+
        lda #LIST_ROWS/2        ; (not on the screen: the middle)
:       clc
        adc #LIST_TOP+1
        sta pu_r
        lda #MN_COL
        sta pu_c
        rts
        .segment "HICODE"

; mb_right: the right button pressed (mouse_poll): on a file, that file
; chosen (its row lit, nothing else drawn) and the menu at the pointer
mb_right:
        jsr mouse_cell
        lda mc_row
        sec
        sbc #LIST_TOP
        cmp #LIST_ROWS
        bcs mn_r
        adc top                 ; (carry clear)
        cmp nfiles
        bcs mn_r
        ldx mc_col
        cpx #39                 ; (the scroll bar)
        bcs mn_r
        cmp sel
        beq @m
        pha
        lda sel                 ; the old row back to paper, the new lit
        ldx #COL_PAPER
        jsr mn_lite
        pla
        sta sel
        ldx #COL_SEL
        jsr mn_lite
@m:     lda #0
        sta click_ok
        lda #MB_RIGHT
        sta pu_btn
        ldy #$FF
        jsr mn_make
        bcs mn_r
        jsr popup_ptr
mn_do:  bcs @no
        tax
        lda mn_act,x
        bmi @app
        beq @open
        .if MB_EDIT
        cmp #MN_EDIT
        bne :+
        jmp k_edit
:
        .endif
        .if MB_BOOT
        cmp #MN_BOOT
        bne :+
        jmp k_boot
:       cmp #MN_MNTA
        bcc :+
        jmp k_mnt               ; (A: 'A', 'B')
:
        .endif
        lda #<txt_ginfo         ; GET INFO...
        ldx #>txt_ginfo
        jmp k_open
@open:  jmp k_run
@app:   and #$7F
        jmp k_app
@no:    lda in_p1               ; (a click outside: not a click on the list)
        and #MB_LEFT
        sta mb_prev
mn_r:   rts

; mn_lite: file A's row, if on the screen, in colour X (columns 0-38)
mn_lite:
        stx mn_c
        sec
        sbc top
        cmp #LIST_ROWS
        bcs @r
        adc #LIST_TOP
        tax
        lda #0
        jsr set_pos
        ldy #38
        lda mn_c
:       sta (colp),y
        dey
        bpl :-
@r:     rts

; mn_make: the chosen file's menu at MN_BUF: A/X it, Y kept; carry set:
; no file
mn_make:
        sty mn_y
        lda nfiles
        bne :+
        sec
        rts
:       lda #0
        sta pu_hook+1
        sta mn_n
        sta mn_w
        lda #<(MN_BUF+2)
        sta MN_P
        lda #>(MN_BUF+2)
        sta MN_P+1
        lda #$FF                ; the app OPEN uses (none: $FF)
        sta mn_def
        lda sel
        jsr doc_ext
        bcs @d
        ldx sel
        lda f_type,x
        cmp #'P'
        beq @nd
        jsr doc_type
        bcc @nd
@d:     sta mn_def              ; (X: de_i)
        lda doc_opt,x           ; a kind with a run switch (.FOR/R): RUN,
        beq @nd                 ;  then OPEN (0.73)
        lda #MN_OPEN
        ldx #<t_run
        ldy #>t_run
        jsr mn_item
        lda mn_def              ; (OPEN: as OPEN WITH its own app)
        ora #$80
        bne @op
@nd:    lda #MN_OPEN
@op:    ldx #<t_open
        ldy #>t_open
        jsr mn_item
        lda sel                 ; every kind that fits the file: its app,
        jsr name_addr           ;  when not OPEN's and not in yet
        ldx sel
        lda f_len,x
        sta de_l
        ldx #0
@k:     cpx ndocs
        bcs @kd
        stx mn_i
        txa
        jsr doc_addr
        ldy #0
        lda (ptr),y
        cmp #','
        beq @ty
        jsr name_ends           ; (an extension)
        bcc @nx
        bcs @hit
@ty:    ldx sel                 ; (a type: not a PRG's)
        lda f_type,x
        cmp #'P'
        beq @nx
        iny
        cmp (ptr),y
        bne @nx
@hit:   ldx mn_i
        lda doc_app,x
        cmp mn_def
        beq @nx
        ora #$80
        ldy mn_n
:       dey
        bmi :+
        cmp mn_act,y
        beq @nx
        bne :-
:       ldy mn_n
        cpy #1+MN_WITH
        bcs @kd
        jsr mn_with
@nx:    ldx mn_i
        inx
        bne @k
@kd:    ldx sel                 ; EDIT, BOOT, GET INFO: a PRG, SEQ, USR
        lda f_flag,x
        cmp #FD_FLAG            ; (a fake folder: OPEN alone)
        beq @end
        .if MB_BOOT
        jsr is_image            ; a disk image, of any type: BOOT
        bcc :+
        jsr @bt
        jsr img_iec             ; the Ultimate's own drive: MOUNT A, B
        bne :+
        lda #MN_MNTA
        ldx #<t_mnta
        ldy #>t_mnta
        jsr mn_item
        lda #MN_MNTB
        ldx #<t_mntb
        ldy #>t_mntb
        jsr mn_item
:       ldx sel
        .endif
        lda f_type,x
        cmp #'S'
        beq @ed
        cmp #'U'
        beq @ed
        cmp #'P'
        bne @end
        .if MB_BOOT
        jsr is_image            ; (in already)
        bcs @ed
        jsr @bt
        .endif
@ed:
        .if MB_EDIT
        lda #MN_EDIT
        ldx #<t_edit
        ldy #>t_edit
        jsr mn_item
        .endif
        lda #MN_INFO
        ldx #<t_info
        ldy #>t_info
        jsr mn_item
@end:   lda mn_n
        sta MN_BUF
        ldx mn_w
        inx
        inx                     ; (a blank cell each side)
        stx MN_BUF+1
        lda #<MN_BUF
        ldx #>MN_BUF
        ldy mn_y
        clc
        rts

        .if MB_BOOT
@bt:    lda #MN_BOOT
        ldx #<t_boot
        ldy #>t_boot
        jmp mn_item
        .endif

; mn_with: "OPEN WITH NAME" for app A ($80 + it): NAME its file's name,
; after its last ":", to its "."
mn_with:
        pha
        ldx #<t_with
        ldy #>t_with
        jsr mn_item0
        pla
        and #$7F
        jsr app_addr
        jsr spec_key
:       lda (ptr),y
        beq :+
        cmp #'.'
        beq :+
        jsr ascii_to_font
        jsr mn_put
        iny
        bne :-
:       jmp mn_fin

; mn_item: an item: A what it does, X/Y its text (0 at its end)
mn_item:
        jsr mn_item0
; mn_fin: the item ended: its 0, the width
mn_fin: lda #0
        jsr mn_put
        lda mn_l
        cmp mn_w
        bcc :+
        sta mn_w
:       inc mn_n
        rts
; mn_item0: an item begun: A what it does, X/Y its text (to its 0)
mn_item0:
        stx ptr
        sty ptr+1
        ldx mn_n
        sta mn_act,x
        ldy #0
        sty mn_l
:       lda (ptr),y
        beq :+
        jsr mn_put
        iny
        bne :-
:       rts

; mn_put: A into the item, counted (0 not counted); Y kept
mn_put: sty mn_t
        ldy #0
        sta (MN_P),y
        inc MN_P
        bne :+
        inc MN_P+1
:       cmp #1
        bcc :+
        inc mn_l
:       ldy mn_t
        rts

; pu_tick: a frame while the menu is open: the pointer follows the mouse;
; port 1's lines read as keys by the KERNAL's scan: none; the joystick
; as the cursor keys and RETURN (joy_key), by the keyboard buffer
        .segment "CODE"         ; (HICODE is full)
pu_tick:
        lda frame
:       cmp frame
        beq :-
        jsr mouse_get           ; (the IRQ reads the ports, moves the pointer)
        lda in_p1
        beq :+
        lda #0
        sta NDX
:       jsr joy_key
        beq :+
        sta KEYD
        lda #1
        sta NDX
:       lda mouse_on            ; no mouse: port 1's fire is no click
        ora pu_btn
        bne :+
        sta in_p1
:       jmp mouse_move
        .segment "HICODE"

t_open:  fcode "OPEN"
         .byte 0
t_run:   fcode "RUN"
         .byte 0
t_with:  fcode "OPEN WITH "
         .byte 0
         .if MB_EDIT
t_edit:  fcode "EDIT"
         .byte 0
         .endif
         .if MB_BOOT
t_boot:  fcode "BOOT"
         .byte 0
t_mnta:  fcode "MOUNT A"
         .byte 0
t_mntb:  fcode "MOUNT B"
         .byte 0
txt_mnt: .byte "//:MOUNT", 0
         .endif
t_info:  fcode "GET INFO..."
         .byte 0
txt_ginfo: .byte "//:GETINFO", 0

        .segment "HIBSS"
mn_act:  .res 2+MN_WITH+5       ; each item: what it does
mn_n:    .res 1
mn_w:    .res 1
mn_l:    .res 1
mn_y:    .res 1
mn_i:    .res 1
mn_t:    .res 1
mn_c:    .res 1
mn_def:  .res 1
        .segment "HICODE"
