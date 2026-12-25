; ===========================================================================
; diskutil_dir.inc - DISK UTILITY's directory window (docs/DISKUTIL.md):
; the list, its changes, WRITE; and the drives with no CBM blocks (sd2iec,
; CMD, the Ultimate's software IEC drive, VICE's host folder) by their DOS.
;
; The entries are dupcore's (ENT, 32 bytes each; ORD their order); a DOS
; drive's listing (fdir.inc's records) is put there in the same form, so
; one list draws both: dw_dos 0 a CBM directory, 1 a DOS drive's, 2 its
; partitions. VL: the rows, each the entry's place in ORD (bit 6 of the
; high byte: in a fake folder); vsel, vtop, vend point into it.
;
; A CBM directory's changes are made in memory (dw_ch counts them, dw_ord:
; the order changed too) and written together: WRITE asks, compares the
; disk's name and each directory block with what was read (sum_lo, sum_hi),
; keeps the undo copy, then dir_save with its verify. SCRATCH is the
; drive's own S0:, at once.
;
; In the overlay (diskutil.cfg: OVL) but for what runs after an undo copy.
; ===========================================================================

F_SHUT = $10                    ; a fake folder closed
F_LONG = $08                    ; a DOS drive's name longer than 16
F_UP   = $04                    ; the row "..": out of this folder

DW_HEAD = 2
DW_ROW  = 3                     ; the list, rows 3-21
DW_N    = 19
DW_BAR  = 30                    ; the scroll bar's column
DW_BTN  = 32                    ; the buttons' column (rows 3, 5, ...)
NDB     = 10

        .segment "OVL"

; k_dir: the chosen drive's directory
k_dir:  jsr need_disk
        cmp #1
        beq @cbm
        cmp #2
        beq @dos
        jmp need_say
@cbm:   lda ent_ok              ; (read with the panel)
        bne :+
        jsr read_panel
        lda pstate
        cmp #1
        bne @r
:       lda #0
        sta dw_dos
        beq dw_new
@dos:   lda #1
        jmp dd_show
@r:     rts
; dw_new: the window on what is in ENT, its first row chosen
dw_new: lda #1
        sta wmode
        lda #0
        sta dw_ch
        sta dw_ord
        sta dw_mv
        ldx dw_stay             ; (after a rename, a scratch: as it was)
        bne :+
        sta dw_ent
        sta dw_ent+1
        jsr vw_top
:       lda #0
        sta dw_stay
        jsr vw_build
        jmp dw_draw

vw_top: lda #<VL
        sta vtop
        sta vsel
        lda #>VL
        sta vtop+1
        sta vsel+1
        rts

; dw_again: after a write of ours, the disk read again: the window as it
; is now, or the drives when there is no directory any more
dw_again:
        lda wmode
        beq @r
        lda pstate
        cmp #1
        bne dw_shut
        lda #0
        sta dw_ch
        sta dw_ord
        jsr vw_build
        jmp dw_draw
@r:     rts
dw_shut:
        lda #0
        sta wmode
        jmp draw_screen

; dw_leave: carry clear when the window may go: no changes, or written, or
; let go
dw_leave:
        lda wmode
        cmp #1
        bne @y
        lda dw_dos
        bne @y
        lda dw_ch
        beq @y
        lda #3
        ldx #dt_chg-dl_txt
        jsr dlg
        jsr dlg_disk
        dlgs "ITS DIRECTORY HAS CHANGES"
        dlgs "NOT WRITTEN YET"
        lda #<btn_wdc
        ldy #>btn_wdc
        jsr dlg_ask
        cmp #'D'
        beq @dis
        cmp #'W'
        bne @no
        jsr dw_write_go
        lda dw_ch               ; (not written: stay)
        bne @no
@y:     clc
        rts
@dis:   lda #0                  ; let go: read again when wanted
        sta ent_ok
        sta dw_ch
        lda #1
        sta rd_wait
        clc
        rts
@no:    jsr dw_status
        sec
        rts

k_back: jsr dw_leave
        bcs :+
        jmp dw_shut
:       rts

; ---------------------------------------------------------------------------
; The rows

; vw_build: VL from ORD: each used entry, but not those in a closed fake
; folder; vsel on dw_ent's row (its folder's when it is in a closed one)
vw_build:
        lda #<VL
        sta oq
        sta vend
        lda #>VL
        sta oq+1
        sta vend+1
        lda #<ORD
        sta op
        lda #>ORD
        sta op+1
        lda #0
        sta vw_in
        sta dw_n
        sta dw_n+1
        sta dw_fnd
@e:     jsr op_used
        bne :+
        jmp @end
:       jsr op_p1
        ldy #R_FL
        lda (p1),y
        and #F_USED
        beq @nx
        inc dw_n
        bne :+
        inc dw_n+1
:       lda (p1),y
        bpl @file
        ldx #0                  ; a separator: with a label a folder
        ldy #R_LL
        lda (p1),y
        beq :+
        ldx #$40
        ldy #R_FL
        lda (p1),y
        and #F_SHUT
        beq :+
        ldx #$C0
:       stx vw_in
        lda #0
        beq @put
@file:  lda vw_in
        bmi @hid
@put:   pha                     ; (its row: bit 6 in a folder)
        ldy #0
        lda op
        sta (oq),y
        iny
        pla
        ora op+1
        sta (oq),y
        lda oq
        sta vlast
        clc
        adc #2
        sta oq
        lda oq+1
        sta vlast+1
        adc #0
        sta oq+1
@hid:   lda p1                  ; the one that was chosen
        cmp dw_ent
        bne @nx
        lda p1+1
        cmp dw_ent+1
        bne @nx
        lda vlast
        sta vsel
        lda vlast+1
        sta vsel+1
        inc dw_fnd
@nx:    jsr op_next
        jmp @e
@end:   lda oq
        sta vend
        lda oq+1
        sta vend+1
        ; (falls into vw_fix)

; vw_fix: vsel on a row, dw_ent its entry; vtop so that it is seen
vw_fix: lda vsel                ; vsel below vend
        cmp vend
        lda vsel+1
        sbc vend+1
        bcc :+
        lda vend
        sec
        sbc #2
        sta vsel
        lda vend+1
        sbc #0
        sta vsel+1
:       lda vsel                ; (no rows: VL)
        cmp #<VL
        lda vsel+1
        sbc #>VL
        bcs :+
        jsr vw_top
:       jsr vw_ent
        lda vsel                ; above the top
        cmp vtop
        lda vsel+1
        sbc vtop+1
        bcs :+
        lda vsel
        sta vtop
        lda vsel+1
        sta vtop+1
:       lda vsel                ; below the last row
        sec
        sbc vtop
        tax
        lda vsel+1
        sbc vtop+1
        bne @dn
        cpx #DW_N*2
        bcc vw_max
@dn:    lda vsel
        sec
        sbc #(DW_N-1)*2
        sta vtop
        lda vsel+1
        sbc #0
        sta vtop+1
; vw_max: vtop no further than the last full window (vmax)
vw_max: lda vend
        sec
        sbc #DW_N*2
        sta vmax
        lda vend+1
        sbc #0
        sta vmax+1
        lda vmax
        cmp #<VL
        lda vmax+1
        sbc #>VL
        bcs :+
        lda #<VL
        sta vmax
        lda #>VL
        sta vmax+1
:       lda vmax
        cmp vtop
        lda vmax+1
        sbc vtop+1
        bcs :+
        lda vmax
        sta vtop
        lda vmax+1
        sta vtop+1
:       lda vtop
        cmp #<VL
        lda vtop+1
        sbc #>VL
        bcs :+
        lda #<VL
        sta vtop
        lda #>VL
        sta vtop+1
:       rts

; vw_ent: dw_ent the chosen row's entry
vw_ent: jsr dw_p1
        bcs :+
        lda p1
        sta dw_ent
        lda p1+1
        sta dw_ent+1
:       rts

; dw_p1: the chosen row's: op its place, p1 its entry, A its flags; carry
; set when there are no rows
dw_p1:  lda vsel
        sta oq
        lda vsel+1
        sta oq+1
; vl_p1: the row at oq
vl_p1:  lda oq
        cmp vend
        lda oq+1
        sbc vend+1
        bcs @r
        ldy #0
        lda (oq),y
        sta op
        iny
        lda (oq),y
        and #$BF
        sta op+1
        jsr op_p1
        ldy #R_FL
        lda (p1),y
        clc
@r:     rts

; ---------------------------------------------------------------------------
; Drawing

dw_draw:
        jsr cls
        ldx #HEAD_ROW
        ldy #0
        jsr at
        lda #COL_BTN            ; the back button
        sta pcol
        lda #CH_LEFT
        jsr putc
        lda #<txt_drives
        ldy #>txt_drives
        jsr pr
        jsr paper
        ldx #HEAD_ROW
        ldy #9
        jsr at
        lda dw_dos
        cmp #2
        bne :+
        lda #<txt_partof
        ldy #>txt_partof
        jsr pr
        lda udrv
        jsr pdec8
        jmp @hd
:       lda udrv
        jsr pdec8
        lda #':'
        jsr putch
        lda #' '
        jsr putch
        jsr pr_pcn
@hd:    ldx #DW_HEAD
        ldy #0
        jsr at
        lda #<txt_dwhd
        ldy #>txt_dwhd
        jsr pr
        jsr dw_btns
        jsr dw_list
        jmp dw_status

; dw_btns: the buttons, a column; greyed (the word on the paper) when the
; list, the drive or the missing REU does not let them
dw_btns:
        ldx #0
@b:     stx bb_i
        txa
        asl a
        clc
        adc #DW_ROW
        tax
        ldy #DW_BTN
        jsr at
        ldx bb_i
        lda db_key,x
        jsr db_on               ; A its colour, 0 greyed
        sta bt_col
        ldx bb_i
        lda db_off,x
        clc
        adc #<db_txt
        sta cp
        lda #>db_txt
        adc #0
        sta cp+1
        lda db_kp,x             ; (its key letter's place)
        sta bb_n
        ldy #0
@c:     lda bt_col
        bne :+
        lda #COL_PAPER
        bne :++
:       cpy bb_n
        bne :+
        lda #COL_KEY
:       sta pcol
        lda (cp),y
        jsr putch
        iny
        cpy #8
        bcc @c
        ldx bb_i
        inx
        cpx #NDB
        bcc @b
        rts
; db_on: the colour of the button of key A
db_on:  ldx dw_dos
        beq @cbm
        cmp #'P'                ; a DOS drive: rename, scratch, folders,
        beq @parts              ;  its partitions; the order only to look
        cpx #2
        beq @grey
        cmp #'S'
        beq @y
        ldx #1                  ; (and not what PROFILE found missing)
        cmp #'R'
        beq @p
        inx
        cmp #'C'
        beq @p
        ldx #4
        cmp #'F'
        bne @grey
@p:
.if DU_PROFILE
        ldy cur
        txa
        and pf_no,y
        bne @grey
.endif
        jmp @y
@grey:  lda #0
        rts
@parts: lda pparts
        beq @grey
@y:     lda #COL_BTN
        rts
@cbm:   cmp #'P'
        beq @grey
        ldx pundo               ; 2: no REU
        cpx #2
        beq @grey
        cmp #'U'
        bne :+
        lda pundo
        beq @grey
        bne @y
:       cmp #'W'
        bne :+
        lda dw_ch
        beq @grey
        lda #COL_ON             ; (changes to be written: lit)
        rts
:       cmp #'M'
        bne @y
        lda dw_mv
        beq @y
        lda #COL_ON
        rts

; dw_list: the rows from vtop, the scroll bar
dw_list:
        lda vtop
        sta oq
        lda vtop+1
        sta oq+1
        lda #0
        sta dw_r
@l:     jsr dw_rowp
        lda oq
        clc
        adc #2
        sta oq
        bcc :+
        inc oq+1
:       inc dw_r
        lda dw_r
        cmp #DW_N
        bcc @l
        jmp dw_sbar
; dw_rowp: row dw_r: the one at oq
dw_rowp:
        lda dw_r
        clc
        adc #DW_ROW
        tax
        ldy #0
        jsr at
        jsr paper
        lda ent_ok              ; (UNDO's copy is over the entries: paper)
        ora dw_dos
        beq @pap
        jsr vl_p1
        bcc @some
@pap:   ldx #DW_BAR             ; past the end: paper
@sp:    lda #' '
        jsr putch
        dex
        bne @sp
        lda ent_ok
        ora dw_dos
        beq @r
        lda dw_r                ; (none at all: said)
        bne @r
        ldx #DW_ROW
        ldy #6
        jsr at
        lda #<txt_empty
        ldy #>txt_empty
        jmp pr
@r:     rts
@some:  sta dw_fl
        lda oq
        cmp vsel
        bne :+
        lda oq+1
        cmp vsel+1
        bne :+
        lda #COL_SEL
        ldx dw_mv
        beq @cs
        lda #COL_ON
@cs:    sta pcol
:       ldy #R_SIZE+1           ; the blocks
        lda (p1),y
        tax
        dey
        lda (p1),y
        bit dw_fl               ; (a fake folder: none)
        bmi @nob
        pha
        lda dw_fl
        and #F_UP
        bne @nob0
        pla
        ldy #5
        jsr pnr
        jmp @ic
@nob0:  pla
@nob:   jsr sp5
@ic:    lda #' '
        jsr putch
        ldy #1                  ; its picture: a folder's
        lda (oq),y
        and #$40
        sta dw_t                ; (in a folder)
        bit dw_fl
        bpl @nosep
        ldy #R_LL
        lda (p1),y
        beq @plain              ; (a folder's end: its dashes)
        lda #CH_DISCLOSE_ON
        ldx dw_fl
        pha
        txa
        and #F_SHUT
        beq :+
        pla
        lda #CH_DISCLOSE
        pha
:       pla
        jsr putc
        jsr rec_label           ; its name without the dashes
        ldx #0
:       cpx lablen
        bcs @pad
        lda lab,x
        jsr putch
        inx
        bne :-
@nosep: ldy #R_TYP
        lda (p1),y
        and #$0F
        cmp #6
        bcc @plain
        cmp #8
        beq @plain
        lda #CH_FOLDER
        bne :+
@plain: lda #CH_BLOCK
:       jsr putc
        lda dw_t                ; in a folder: a step in
        beq :+
        lda #' '
        jsr putch
:       ldx #0
:       txa
        clc
        adc #R_NAME
        tay
        lda (p1),y
        cmp #$A0
        beq @pad
        jsr putch
        inx
        cpx #16
        bcc :-
@pad:   lda cx
        cmp #25
        bcs :+
        lda #' '
        jsr putch
        jmp @pad
:       bit dw_fl
        bpl :+
        ldx #5                  ; (a fake folder: no type)
@s4:    lda #' '
        jsr putch
        dex
        bne @s4
        rts
:       ldy #R_TYP              ; "*PRG<"
        lda (p1),y
        sta dw_t
        ldx #' '
        and #$80
        bne :+
        ldx #'*'
:       txa
        jsr putch
        lda dw_t
        and #$0F
        sta tt
        asl a
        adc tt
        tax
        ldy #3
:       lda dw_types,x
        jsr putch
        inx
        dey
        bne :-
        lda dw_t
        and #$40
        beq :+
        lda #'<'
        bne :++
:       lda #' '
:       jmp putch
sp5:    ldy #5
:       lda #' '
        jsr putch
        dey
        bne :-
        rts

; dw_sbar: the scroll bar (nothing when all rows are seen)
dw_sbar:
        lda vmax                ; steps: vmax - VL
        sec
        sbc #<VL
        sta sb_m
        lda vmax+1
        sbc #>VL
        sta sb_m+1
        ora sb_m
        sta tt
        lda vtop                ; the thumb: (vtop - VL) * 18 / steps
        sec
        sbc #<VL
        sta sb_v
        lda vtop+1
        sbc #>VL
        sta sb_v+1
        lda #0
        sta sb_r
        sta sb_r+1
        sta sb_t
        ldx tt
        beq @draw
        ldx #DW_N-1
@m:     lda sb_r
        clc
        adc sb_v
        sta sb_r
        lda sb_r+1
        adc sb_v+1
        sta sb_r+1
        lda sb_r
        cmp sb_m
        lda sb_r+1
        sbc sb_m+1
        bcc :+
        sta sb_r+1
        lda sb_r
        sbc sb_m
        sta sb_r
        inc sb_t
:       dex
        bne @m
@draw:  ldx #0
@d:     stx dl_i
        txa
        clc
        adc #DW_ROW
        tax
        ldy #DW_BAR
        jsr at
        jsr paper
        lda #CH_BLOCK
        ldx tt
        beq @p
        lda #CH_SB_TRACK
        ldx dl_i
        cpx sb_t
        bne @p
        lda #CH_SB_THUMB
@p:     jsr putc
        ldx dl_i
        inx
        cpx #DW_N
        bcc @d
        rts

; dw_status: what the list has; changes to write
dw_status:
        lda #0
        sta msg_t
        jsr clear_status
        ldx #STA_ROW
        ldy #1
        jsr at
        lda dw_mv
        beq :+
        lda #COL_EDIT
        sta pcol
        lda #<txt_mving
        ldy #>txt_mving
        jmp pr
:       lda dw_dos
        bne @n
        lda dw_ch
        beq @n
        lda #COL_EDIT
        sta pcol
        lda #<txt_dchgs
        ldy #>txt_dchgs
        jsr pr
        lda dw_ch
        jsr pdec8
        lda #<txt_chgs
        ldy #>txt_chgs
        jmp pr
@n:     lda dw_n
        ldx dw_n+1
        jsr pnum
        lda #<txt_ents
        ldy #>txt_ents
        ldx dw_full
        beq :+
        lda #<txt_more
        ldy #>txt_more
:       jsr pr
        lda dw_dos
        cmp #2
        beq @r
        lda #<txt_comma
        ldy #>txt_comma
        jsr pr
        jmp pr_free
@r:     rts
; pr_free: pfree BLOCKS FREE
pr_free:
        lda pfree
        and pfree+1
        cmp #$FF
        beq @big
        lda pfree
        ldx pfree+1
        jsr pnum
        lda #<txt_bfree
        ldy #>txt_bfree
        jmp pr
@big:   lda #<txt_16mb
        ldy #>txt_16mb
        jmp pr

; ---------------------------------------------------------------------------
; Going along the rows

kd_up:  lda #1
        .byte $2C
kd_pgu: lda #DW_N-1
        sta dw_c
:       jsr sel_up
        dec dw_c
        bne :-
        beq dw_moved
kd_dn:  lda #1
        .byte $2C
kd_pgd: lda #DW_N-1
        sta dw_c
:       jsr sel_dn
        dec dw_c
        bne :-
dw_moved:
        jsr vw_fix
        jmp dw_list
kd_home:
        jsr vw_top
        jmp dw_moved
kd_end: lda vend
        sta vsel
        lda vend+1
        sta vsel+1
        jmp dw_moved
sel_up: lda vsel
        cmp #<VL
        bne :+
        lda vsel+1
        cmp #>VL
        beq @r
:       lda vsel
        sec
        sbc #2
        sta vsel
        bcs @r
        dec vsel+1
@r:     rts
sel_dn: lda vsel
        clc
        adc #2
        tax
        lda vsel+1
        adc #0
        tay
        cpx vend
        sbc vend+1
        bcs @r
        stx vsel
        sty vsel+1
@r:     rts

; kd_open: RETURN: a fake folder opened or closed, a folder gone into, a
; file's menu
kd_open:
        jsr dw_p1
        bcs @r
        bpl @file
        ldy #R_LL               ; (a folder's end: nothing to open)
        lda (p1),y
        beq @r
        ldy #R_FL
        lda (p1),y
        eor #F_SHUT
        sta (p1),y
        jsr vw_build
        jmp dw_list
@file:  ldx dw_dos
        beq @menu
        dex
        beq :+
        jmp dd_cp               ; a partition: in it
:       and #F_UP
        beq :+
        jmp dd_up
:       ldy #R_TYP
        lda (p1),y
        and #$0F
        cmp #6
        bne @menu
        jmp dd_cd
@menu:  jmp menu_key
@r:     rts

; kd_spc: SPACE: a fake folder opened or closed; in one, it closed
kd_spc: jsr dw_p1
        bcs @r
        bmi @t
        ldy #1                  ; (in a folder: up to its row)
        lda (oq),y
        and #$40
        beq @r
:       jsr sel_up
        jsr dw_p1
        bpl :-
@t:     jsr vw_ent
        jmp kd_open
@r:     rts

; ---------------------------------------------------------------------------
; The changes in memory (a CBM directory)

; ed_ok: carry clear when the CBM directory may be changed and there is a
; chosen entry (p1, op); else said
ed_ok:  lda dw_dos
        beq :+
        lda #<txt_noord
        ldy #>txt_noord
        jmp say_c
:       jsr need_undo
        bcs @r
        jsr dw_p1
@r:     rts
say_c:  jsr smsg
        sec
        rts
; ed_done: p1's entry changed (or, ed_ordd, the order): counted, shown
ed_done:
        jsr mark_dirty
        jmp ed_cnt
ed_ordd:
        lda #1
        sta dw_ord
ed_cnt: inc dw_ch
        bne :+
        dec dw_ch               ; (255 is many)
:       jsr vw_build
        jsr dw_btns
        jsr dw_list
        jmp dw_status

; LOCK: the entry's lock on or off
kd_lock:
        jsr ed_ok
        bcs @r
        ldy #R_TYP
        lda (p1),y
        eor #$40
        sta (p1),y
        jmp ed_done
@r:     rts

; TYPE: SEQ, PRG or USR
kd_type:
        jsr ed_ok
        bcs @r
        bmi @no
        ldy #R_TYP
        lda (p1),y
        and #7
        beq @no
        cmp #4
        bcs @no
        sbc #0                  ; (carry clear: - 1)
        sta tt
        jsr pu_place
        lda #<mn_types
        ldx #>mn_types
        ldy tt
        jsr popup
        jsr pu_done
        bcs @r
        adc #1
        sta tt
        jsr dw_p1
        ldy #R_TYP
        lda (p1),y
        and #$F8
        ora tt
        cmp (p1),y
        beq @r
        sta (p1),y
        jmp ed_done
@no:    lda #<txt_notype
        ldy #>txt_notype
        jmp smsg
@r:     rts
; pu_place: a menu opened by a key: beside the buttons
pu_place:
        lda #0
        sta pu_btn
        lda #DW_ROW+2
        sta pu_r
        lda #26
        sta pu_c
        rts

; SORT: each folder's files by name, type or size; FOLDERS by their names
; (a DOS drive's: only how it is shown)
kd_sort:
        lda dw_dos
        cmp #2
        beq @r
        cmp #1
        beq :+
        jsr need_undo
        bcs @r
:       jsr pu_place
        lda #<mn_sort
        ldx #>mn_sort
        ldy #0
        jsr popup
        jsr pu_done
        bcs @r
        cmp #3
        beq @f
        sta key
        jsr ord_sort
        lda dw_dos              ; (".." first again)
        beq @d
        jsr ord_up
        jsr vw_build
        jmp dw_list
@f:     jsr gsort
        lda dw_dos
        beq @d
        jsr vw_build
        jmp dw_list
@d:     jmp ed_ordd
@r:     rts
; ord_up: ENT's first (the row "..") to the front of ORD
ord_up: lda ENT+R_FL
        ora #F_MARK
        sta ENT+R_FL
        lda #<ORD
        sta op
        lda #>ORD
        sta op+1
        jsr mv_ord
        lda ENT+R_FL
        and #<~F_MARK
        sta ENT+R_FL
        rts

; RENAME: the name typed (an entry's in memory; a DOS drive's R:, asked)
kd_ren: lda dw_dos
        beq :+
        jmp dd_ren
:       jsr ed_ok
        bcs @r
        jsr nm_p1
        lda #<txt_rname
        ldy #>txt_rname
        jsr get_nm16
        bcs @r
        jsr dw_p1               ; (the drawing used it)
        jsr nm_taken
        bcs @r
        ldy #R_NAME
        ldx #0
:       lda nm_buf,x
        cpx nm_len
        bcc :+
        lda #$A0
:       sta (p1),y
        iny
        inx
        cpx #16
        bcc :--
        ldy #R_FL               ; (a separator now, or not any more)
        lda (p1),y
        and #F_SHUT
        sta tt
        jsr rec_label
        lda #F_USED
        bcc :+
        ldy #R_LL
        lda lablen
        sta (p1),y
        lda #F_USED|F_SEP
        ora tt
:       ldy #R_FL
        sta (p1),y
        jmp ed_done
@r:     rts
; nm_p1: nm_buf = p1's name
nm_p1:  ldy #R_NAME
        ldx #0
:       lda (p1),y
        cmp #$A0
        beq :+
        sta nm_buf,x
        iny
        inx
        cpx #16
        bcc :-
:       stx nm_len
        rts
; get_nm16: a file's name typed after the text at A/Y; carry set when
; cancelled, empty or not a name (said)
get_nm16:
        ldx #16
        stx le_max
        jsr get_name
        bcs @can
        lda nm_len
        beq @can
        bne nm_chk
@can:   lda #<txt_cancel
        ldy #>txt_cancel
        jmp say_c
; nm_chk: carry set, and said, when nm_buf has a character that a drive
; reads as part of a command or a pattern
nm_chk: ldx #0
@c:     cpx nm_len
        bcs @y
        lda nm_buf,x
        ldy #NBADC-1
:       cmp nm_badc,y
        beq @bad
        dey
        bpl :-
        inx
        bne @c
@y:     clc
        rts
@bad:   lda #<txt_badc
        ldy #>txt_badc
        jmp say_c
; nm_taken: carry set, and said, when another entry than p1 has the name
; in nm_buf (p1 kept)
nm_taken:
        jsr nm_count
        beq :+
        lda #<txt_taken
        ldy #>txt_taken
        jmp say_c
:       clc
        rts
; nm_count: A (Z) how many entries but p1 have the name nm_buf
nm_count:
        lda p1
        sta nc_p
        lda p1+1
        sta nc_p+1
        lda #0
        sta nc_n
        jsr p1_first
@e:     beq @d
        ldy #R_FL
        lda (p1),y
        and #F_USED
        beq @nx
        lda p1
        cmp nc_p
        bne :+
        lda p1+1
        cmp nc_p+1
        beq @nx
:       ldy #R_NAME
        ldx #0
@c:     cpx nm_len
        bcs @end
        lda (p1),y
        cmp nm_buf,x
        bne @nx
        iny
        inx
        cpx #16
        bcc @c
@hit:   inc nc_n
@nx:    jsr p1_next
        jmp @e
@end:   lda (p1),y
        cmp #$A0
        beq @hit
        bne @nx
@d:     lda nc_p
        sta p1
        lda nc_p+1
        sta p1+1
        lda nc_n
        rts

; FOLDER: a new fake folder above the chosen row, its name typed (none:
; the end of a folder); a DOS drive's: MD:
kd_fold:
        lda dw_dos
        beq :+
        jmp dd_md
:       jsr need_undo
        bcc :+
        rts
:
        lda o_used              ; an empty entry?
        cmp o_end
        bne :+
        lda o_used+1
        cmp o_end+1
        bne :+
        lda #<txt_dfull
        ldy #>txt_dfull
        jmp smsg
:       lda #0
        sta nm_len
        lda #12
        sta le_max
        lda #<txt_fold
        ldy #>txt_fold
        jsr get_name
        bcs @can
        jsr nm_chk
        bcs @r
        ldx nm_len              ; the dashes: 4, 2 round a long one; no
        ldy #4                  ;  name: 8 and 8
        cpx #9
        bcc :+
        ldy #2
:       cpx #0
        bne :+
        ldy #8
:       sty dash
        jsr dw_p1               ; above this one (none: at the start)
        bcc :+
        lda #<ORD
        sta op
        lda #>ORD
        sta op+1
:       lda op
        pha
        lda op+1
        pha
        lda o_used
        sta op
        lda o_used+1
        sta op+1
        jsr op_p1
        lda #<nm_buf
        sta np
        lda #>nm_buf
        sta np+1
        lda nm_len
        sta tmp
        jsr mark_dirty
        jsr sep_make
        ldy #R_LL
        lda nm_len
        sta (p1),y
        ldy #R_FL
        lda #F_USED|F_SEP|F_MARK
        sta (p1),y
        lda p1
        sta dw_ent
        lda p1+1
        sta dw_ent+1
        pla
        sta op+1
        pla
        sta op
        jsr mv_ord
        jsr mk_clr
        jmp ed_ordd
@can:   lda #<txt_cancel
        ldy #>txt_cancel
        jmp smsg
@r:     rts
; mk_clr: no entry marked
mk_clr: jsr p1_first
@e:     beq @r
        ldy #R_FL
        lda (p1),y
        and #<~F_MARK
        sta (p1),y
        jsr p1_next
        jmp @e
@r:     rts

; ---------------------------------------------------------------------------
; MOVE: M picks the entry up (a closed folder with its files), CRSR moves
; it, RETURN (M) puts it down, RUN/STOP puts it back; or dragged

kd_move:
        lda dw_mv
        bne mv_drop
        jsr ed_ok
        bcs :+
        jsr mv_pick
        jsr dw_btns
        jsr dw_list
        jmp dw_status
:       rts
; mv_pick: the entry at op marked (a closed folder's too), mv_was the one
; after them
mv_pick:
        lda #1
        sta dw_mv
        lda #0
        sta mv_did
        ldy #R_FL
        lda (p1),y
        sta tt                  ; F_SEP and F_SHUT: a group
        sta mv_sep
@m:     ldy #R_FL
        lda (p1),y
        ora #F_MARK
        sta (p1),y
        jsr op_next
        jsr op_used
        beq @end
        jsr op_p1
        lda tt
        and #F_SEP|F_SHUT
        cmp #F_SEP|F_SHUT
        bne @end
        ldy #R_FL
        lda (p1),y
        bpl @m
@end:   jsr op_p1               ; (at the used ones' end: an empty one or
        lda p1                  ;  none, o_end)
        sta mv_was
        lda p1+1
        sta mv_was+1
        jsr op_end
        bne :+
        lda #0
        sta mv_was+1
:       rts
mv_drop:
        jsr mk_clr
        lda #0
        sta dw_mv
        lda mv_did
        beq :+
        jmp ed_ordd
:       jsr dw_btns
        jsr dw_list
        jmp dw_status
; mv_esc: back where it was
mv_esc: lda #<ORD
        sta op
        lda #>ORD
        sta op+1
:       jsr op_end
        beq @go
        jsr op_p1
        lda p1
        cmp mv_was
        bne @n
        lda p1+1
        cmp mv_was+1
        beq @go
@n:     jsr op_next
        jmp :-
@go:    jsr mv_ord
        jsr mk_clr
        lda #0
        sta dw_mv
        jsr vw_build
        jsr dw_btns
        jsr dw_list
        jmp dw_status
; mv_up, mv_dn: before the row above; after the row below (a closed
; folder's files too). A closed folder steps over whole folders, never into
; an open one, nor before the files that are in none (they would be its)
mv_up:  jsr sel_up_t
        bcs @r
@u:     jsr vl_p1
        tax
        jsr mv_grp
        bne mv_to
        txa
        bmi mv_to               ; (a folder)
        lda oq
        sec
        sbc #2
        sta oq
        bcs :+
        dec oq+1
:       cmp #<VL
        lda oq+1
        sbc #>VL
        bcs @u
@r:     rts
; mv_grp: Z set when a closed folder is moved (X kept)
mv_grp: lda mv_sep
        and #F_SEP|F_SHUT
        cmp #F_SEP|F_SHUT
        rts
mv_dn:  lda vsel
        clc
        adc #2
        sta oq
        lda vsel+1
        adc #0
        sta oq+1
        jsr vl_p1
        bcc :+
        rts
:       tax                     ; a file onto a closed folder: opened, the
        and #F_SHUT             ;  file its first
        beq :+
        lda mv_sep
        bmi :+
        txa
        and #<~F_SHUT
        sta (p1),y
        tax
:       stx tt
@n:     jsr op_next
        jsr op_used
        beq mv_to
        jsr mv_grp
        beq :+
        lda tt
        and #F_SEP|F_SHUT
        cmp #F_SEP|F_SHUT
        bne mv_to
:       jsr op_p1
        ldy #R_FL
        lda (p1),y
        bpl @n
mv_to:  jsr mv_ord
        inc mv_did
        bne :+
        inc mv_did
:       jsr vw_build
        jmp dw_list
sel_up_t:                       ; oq the row above; carry set: none
        lda vsel
        sec
        sbc #2
        sta oq
        lda vsel+1
        sbc #0
        sta oq+1
        lda oq
        cmp #<VL
        lda oq+1
        sbc #>VL
        lda #0
        rol a
        eor #1
        lsr a
        rts

; dw_key: the keys while an entry is picked up (carry set: taken)
dw_key: ldx dw_mv
        beq @no
        cmp #KEY_UP
        beq @u
        cmp #KEY_DOWN
        beq @d
        cmp #KEY_RETURN
        beq @p
        cmp #'M'
        beq @p
        cmp #KEY_STOP
        beq @e
        cmp #KEY_BACK
        beq @e
        cmp #KEY_CLOSE
        beq @e
        sec
        rts
@no:    clc
        rts
@u:     jsr mv_up
        sec
        rts
@d:     jsr mv_dn
        sec
        rts
@p:     jsr mv_drop
        sec
        rts
@e:     jsr mv_esc
        sec
        rts

; ---------------------------------------------------------------------------
; The mouse

; dw_click: the left button at mc_row, mc_col: carry set and A its key
dw_click:
        lda mc_row
        cmp #HEAD_ROW
        bne :+
        lda mc_col              ; the back button
        cmp #7
        bcs @no
        lda #KEY_BACK
        sec
        rts
:       sec
        sbc #DW_ROW
        bcc @no
        sta tt
        lda mc_col
        cmp #DW_BTN
        bcs @btn
        ldx tt
        cpx #DW_N
        bcs @no
        cmp #DW_BAR
        beq @bar
        bcs @no
        jmp dw_press
@btn:   lda tt
        lsr a
        bcs @no
        tax
        cpx #NDB
        bcs @no
        lda db_key,x            ; (a greyed one says why)
        sec
        rts
@no:    clc
        rts
@bar:   lda mc_row              ; the scroll bar: the row under the
        sec                     ;  pointer, while the button is down
        sbc #DW_ROW
        bcs :+
        lda #0
:       cmp #DW_N
        bcc :+
        lda #DW_N-1
:       jsr sb_to
:       jsr wait_frame
        jsr mouse_mv
        lda in_p1
        and #MB_LEFT
        beq @up
        lda mc_row
        pha
        jsr mouse_cell
        pla
        cmp mc_row
        beq :-
        jmp @bar
@up:    sta mb_prev
        clc
        rts
; sb_to: vtop at bar row A: A * steps / 18
sb_to:  tax
        lda #0
        sta sb_r
        sta sb_r+1
        sta sb_v
        sta sb_v+1
        cpx #0
        beq @d
:       lda sb_r
        clc
        adc sb_m
        sta sb_r
        lda sb_r+1
        adc sb_m+1
        sta sb_r+1
        dex
        bne :-
@d:     lda sb_r                ; / 18
        sec
        sbc #DW_N-1
        tax
        lda sb_r+1
        sbc #0
        bcc @e
        stx sb_r
        sta sb_r+1
        inc sb_v
        bne @d
        inc sb_v+1
        bne @d
@e:     lda sb_v                ; (rows are 2 bytes)
        and #$FE
        clc
        adc #<VL
        sta vtop
        lda sb_v+1
        adc #>VL
        sta vtop+1
        jsr vw_max
        jmp dw_list

; dw_point: the row at mc_row chosen; carry set when there is none
dw_point:
        lda mc_col
        cmp #DW_BAR
        bcs @no
        lda mc_row
        sec
        sbc #DW_ROW
        bcc @no0
        cmp #DW_N
        bcs @no
        asl a
        adc vtop
        sta oq
        lda vtop+1
        adc #0
        sta oq+1
        lda oq
        cmp vend
        lda oq+1
        sbc vend+1
        bcs @no
        lda oq
        sta vsel
        lda oq+1
        sta vsel+1
        jsr vw_fix
        jsr dw_list
        clc
        rts
@no0:   sec
@no:    rts

; dw_press: a row pressed: chosen; twice quickly: opened; dragged: moved
dw_press:
        lda dw_mv               ; (picked up by M: put down)
        beq :+
        lda #'M'
        sec
        rts
:       lda vsel
        pha
        lda vsel+1
        pha
        jsr dw_point
        pla
        tay
        pla
        tax
        bcc :+
        clc
        rts
:       cpx vsel                ; the same row again, soon
        bne @one
        cpy vsel+1
        bne @one
        lda fcount
        sec
        sbc dw_when
        cmp #DBL_T
        bcs @one
        lda #KEY_RETURN
        sec
        rts
@one:   lda mc_col              ; a fake folder's triangle
        cmp #6
        bne :+
        jsr dw_p1
        bpl :+
        lda #' '
        sec
        rts
:       lda fcount
        sta dw_when
        lda mc_row
        sta dw_mr
        sta dw_ml
@hold:  jsr wait_frame
        jsr mouse_mv
        lda in_p1
        and #MB_LEFT
        beq @up
        jsr mouse_cell
        lda mc_row              ; which way the pointer went last: only that
        cmp dw_ml               ;  way it moves (a closed folder steps over
        beq :+                  ;  a whole one, past the pointer)
        ror dw_md               ; (bit 7: down)
        sta dw_ml
:       cmp dw_mr
        beq @hold
        ror tt                  ; (bit 7: the pointer is below it)
        lda tt
        eor dw_md
        bmi @hold
        lda dw_mv
        bne @step
        lda dw_dos              ; the first step: picked up
        bne @hold
        jsr rx_ok
        bne @hold
        jsr dw_p1
        bcs @hold
        jsr mv_pick
        jsr dw_btns
        jsr dw_status
@step:  lda mc_row
        cmp dw_mr
        beq @hold
        bcc @u
        lda vsel
        sta oq
        lda vsel+1
        sta oq+1
        jsr mv_dn
        jmp @chk
@u:     jsr mv_up
@chk:   lda vsel                ; the row it is on now
        sec
        sbc vtop
        lsr a
        clc
        adc #DW_ROW
        sta dw_mr
        jmp @hold
@up:    sta mb_prev
        lda dw_mv
        beq @no
        jsr mv_drop
@no:    clc
        rts

; dw_wheel: the wheel: the list moved, the chosen row kept
dw_wheel:
        lda wmode
        cmp #1
        bne @r
        jsr wheel_poll
        lda wheel
        beq @r
        ldy #0
        asl a
        bcc :+
        dey
:       clc
        adc vtop
        sta vtop
        tya
        adc vtop+1
        sta vtop+1
        jsr vw_max
        jmp dw_list
@r:     rts

; ---------------------------------------------------------------------------
; WRITE, SCRATCH

kd_write:
        lda dw_dos
        beq :+
        lda #<txt_noord
        ldy #>txt_noord
        jmp smsg
:       jsr need_undo
        bcs @r
        lda dw_ch
        bne :+
        lda #<txt_nochg
        ldy #>txt_nochg
        jmp smsg
:       lda #3
        ldx #dt_write-dl_txt
        jsr dlg
        jsr dlg_disk
        jsr dlg_nl
        lda #<txt_dchgs
        ldy #>txt_dchgs
        jsr pr
        lda dw_ch
        jsr pdec8
        dlgs "THE UNDO COPY IS KEPT FIRST"
        lda #<btn_write
        ldy #>btn_write
        jsr dlg_ask
        cmp #'W'
        bne :+
        jmp dw_write_go
:       jmp dw_status
@r:     rts
; SCRATCH: S0: by the drive, asked; changes not written yet: those first.
; An entry of no blocks (a separator): out of the list, a change
kd_scr: lda dw_dos
        beq :+
        jmp dd_scr
:       jsr ed_ok
        bcc :+
        rts
:       bmi @ent                ; (a separator)
        ldy #R_TS
        lda (p1),y
        beq @ent
        ldy #R_TYP
        lda (p1),y
        bpl @open
        and #$40
        bne @lock
        jsr nm_p1               ; S0: with a pattern's characters, or two
        jsr nm_chk              ;  of the name, would take others too
        bcs @r
        jsr nm_count
        bne @two
        lda dw_ch
        bne @first
        lda p1
        sta sc_p
        lda p1+1
        sta sc_p+1
        jsr log_clear
        lda #<sc_go
        ldx #>sc_go
        jmp write_act
@ent:   ldy #R_FL               ; out: empty, after the used ones
        lda #F_MARK
        sta (p1),y
        ldy #R_TYP
        lda #0
        sta (p1),y
        jsr mark_dirty
        lda o_end
        sta op
        lda o_end+1
        sta op+1
        jsr mv_ord
        jsr mk_clr
        lda o_used
        sec
        sbc #2
        sta o_used
        bcs :+
        dec o_used+1
:       jmp ed_ordd
@open:  lda #<txt_open
        ldy #>txt_open
        jmp smsg
@lock:  lda #<txt_locked
        ldy #>txt_locked
        jmp smsg
@two:   lda #<txt_two
        ldy #>txt_two
        jmp smsg
@first: lda #<txt_wfirst
        ldy #>txt_wfirst
        jmp smsg
@r:     rts
; dlg_scr: asked: the file nm_buf (p1), its blocks
dlg_scr:
        lda #2
        ldx #dt_scr-dl_txt
        jsr dlg
        jsr dlg_disk
        jsr dlg_nl
        jsr dlg_nm
        lda #<txt_gone
        ldy #>txt_gone
        jsr pr
        lda #<btn_scr
        ldy #>btn_scr
        jsr dlg_ask
        cmp #'S'
        beq :+
        jmp ask_no
:       rts
; dlg_nm: "NAME" (nm_buf), lit
dlg_nm: lda #COL_SEL
        sta pcol
        lda #'"'
        jsr putch
        ldx #0
:       cpx nm_len
        bcs :+
        lda nm_buf,x
        jsr putch
        inx
        bne :-
:       lda #'"'
        jsr putch
        jmp paper
; ---------------------------------------------------------------------------
; The drives with no CBM blocks: listed and changed by their DOS

; dd_chan: the drive's command channel (dupcore's side 0)
dd_chan:
        lda udrv
        sta s_drv
        ldx #0
        jsr sel
        lda c_drv
        ldy c_cmd
        jmp copen
; dd_open: the directory of A letters at X/Y opened; dd_shut: closed, the
; drive's answer shown when it is an error
dd_open:
        pha
        lda udrv
        sta fdr_fcb+FC_DEV
        pla
        jsr fdr_open
        bcc :+
        jsr dd_shut
        ldx #t_nodir-t_msg
        jsr msg
        jmp abort
:       rts
dd_shut:
        jsr fdr_close
        ldx c_cmd
        jsr st_get
        bcc :+
        jsr pr_st
        jmp abort
:       rts

; dd_name: the header's name and ID (pcn); dd_free: the blocks free
dd_name:
        ldx #15
:       lda #$A0
        cpx fdr_rec+DE_NLEN
        bcs :+
        lda fdr_rec+DE_NAME,x
:       sta pcn,x
        dex
        bpl :--
        lda fdr_rec+DE_TEXT
        sta pcn+16
        lda fdr_rec+DE_TEXT+1
        sta pcn+17
        rts
dd_free:
        lda fdr_rec+DE_BLK
        sta pfree
        lda fdr_rec+DE_BLK+1
        sta pfree+1
        rts

; dd_part: its partition, if it has them (G-P): pparts 1, ppnum, ppnam
dd_part:
        lda #0
        sta pparts
        ldx #c_gp-t_cmds
        jsr sendt               ; (its answer: bytes, sbuf)
        lda slen
        jsr pt_gpok
        bcs @r
        sta ppnum
        inc pparts
        ldx #0
:       lda sbuf+3,x
        cmp #$A0
        beq :+
        sta ppnam,x
        inx
        cpx #16
        bcc :-
:       lda #0
        sta ppnam,x
@r:     rts

; dd_show: the listing (A: 1 the directory, 2 the partitions) read and
; shown; not read: said, the drives' window
dd_show:
        sta dw_want
        lda #<txt_rddir
        ldy #>txt_rddir
        jsr smsg_now
        jsr log_clear
        lda #<dd_go
        ldx #>dd_go
        jsr act
        bcs @bad
        lda dw_want
        sta dw_dos
        jmp dw_new
@bad:   ror wa_c                ; (carry set)
        jsr wa_keep
        lda dw_dos              ; (no partitions: the directory again)
        beq :+
        lda wmode
        beq :+
        lda dw_want
        cmp #2
        bne :+
        jsr dw_draw
        jmp wa_show
:       jsr dw_shut
        jmp wa_show

dd_go:  lda #0
        sta ent_ok
        sta dw_full
        jsr dd_chan
        lda #<ENT
        sta p1
        lda #>ENT
        sta p1+1
        lda dw_want
        cmp #2
        beq @pt
        ldx #F_USED|F_UP        ; the first row: ".."
        lda #6
        jsr dd_new
        ldy #R_NAME
        lda #'.'
        sta (p1),y
        iny
        sta (p1),y
        jsr dd_nxt
        lda #1
        ldx #<txt_dir
        ldy #>txt_dir
        bne @op
@pt:    lda #PT_DIRN
        ldx #<pt_dirp
        ldy #>pt_dirp
@op:    jsr dd_open
@l:     jsr STOP
        bne :+
        jmp stopped
:       jsr fdr_next
        bcs @end
        lda fdr_rec+DE_KIND
        cmp #DEK_FILE
        beq @f
        ldx dw_want
        cpx #2
        beq @l
        cmp #DEK_FREE
        bne :+
        jsr dd_free
        jmp @l
:       jsr dd_name
        jmp @l
@f:     jsr dd_ent
        jmp @l
@end:   jsr dd_shut
@fill:  lda p1                  ; the last page filled with empty ones
        beq :+
        ldx #0
        txa
        jsr dd_new
        jsr dd_nxt
        jmp @fill
:       lda p1+1
        sta endpg
        jmp ord_used

; dd_ent: fdr_rec an entry at p1; no room: dw_full
dd_ent: ldx fdr_rec+DE_NLEN     ; ("." and "..": VICE's host folder has
        beq :++                 ;  them; the first row is ours)
        cpx #3
        bcs :++
:       lda fdr_rec+DE_NAME-1,x
        cmp #'.'
        bne :+
        dex
        bne :-
        rts
:       lda p1+1
        cmp #>ENT+37
        bcc :+
        lda #1
        sta dw_full
        rts
:       ldx #F_USED
        lda fdr_rec+DE_FLAG
        and #DEF_SEP
        beq :+
        ldx #F_USED|F_SEP
:       lda fdr_rec+DE_NLEN
        cmp #17
        bcc :+
        txa
        ora #F_LONG
        tax
:       lda fdr_rec+DE_TYPE     ; PART 7, others 8
        cmp #DET_OTHER
        bcc :+
        eor #$0F                ; 7 -> 8, 8 -> 7
:       jsr dd_new
        lda fdr_rec+DE_FLAG
        and #DEF_SPLAT
        beq :+
        ldy #R_TYP
        lda (p1),y
        and #$7F
        sta (p1),y
:       lda fdr_rec+DE_FLAG
        and #DEF_LOCK
        beq :+
        ldy #R_TYP
        lda (p1),y
        ora #$40
        sta (p1),y
:       ldy #R_SIZE
        lda fdr_rec+DE_BLK
        sta (p1),y
        iny
        lda fdr_rec+DE_BLK+1
        sta (p1),y
        ldy #R_LL
        lda fdr_rec+DE_LLEN
        sta (p1),y
        ldy #R_NAME
        ldx #0
:       cpx fdr_rec+DE_NLEN
        bcs dd_nxt
        cpx #16
        bcs dd_nxt
        lda fdr_rec+DE_NAME,x
        sta (p1),y
        iny
        inx
        bne :-
dd_nxt: jmp p1_next
; dd_new: p1 an entry of type A, flags X, no name, no blocks
dd_new: ora #$80
        pha
        ldy #31
        lda #0
:       cpy #R_NAME+16
        bcs :+
        lda #$A0
:       sta (p1),y
        dey
        cpy #R_NAME
        bcs :--
        lda #0
:       sta (p1),y
        dey
        bpl :-
        txa
        ldy #R_FL
        sta (p1),y
        pla
        ldy #R_TYP
        sta (p1),y
        rts

; dd_do: a DOS action at A/X (it asks), then the listing again and its last
; line; cancelled, or refused by the drive: the listing as it is
dd_do:  pha
        txa
        pha
        jsr log_clear
        pla
        tax
        pla
        jsr act
        ror wa_c
        lda wa_x
        beq :+
        lda #0
        sta dw_stay
        lda #<txt_cancel
        ldy #>txt_cancel
        jmp smsg
:       jsr wa_keep
        bit wa_c
        bpl :+
        lda #0
        sta dw_stay
        jsr dw_draw
        jmp wa_show
:       lda #1
        jsr dd_show
        jmp wa_show

; dd_name1: the chosen entry's name in nm_buf, whole and with nothing that
; is a pattern to the drive; carry set: said
dd_name1:
        jsr dw_p1
        bcs @r
        and #F_UP
        bne @no
        ldy #R_FL
        lda (p1),y
        and #F_LONG
        bne @long
        jsr nm_p1
        jmp nm_chk
@long:  lda #<txt_long
        ldy #>txt_long
        jmp say_c
@no:    lda #<txt_choose
        ldy #>txt_choose
        jmp say_c
@r:     rts

; dd_cd: into the chosen folder; dd_up: out of this one; dd_cp: the chosen
; partition
dd_cd:  jsr dw_p1               ; (a long name: its start and *)
        jsr nm_p1
        ldy #R_FL
        lda (p1),y
        and #F_LONG
        beq :+
        ldx nm_len
        lda #'*'
        sta nm_buf,x
        inc nm_len
:       lda #<cd_go
        ldx #>cd_go
        jmp dd_do
cd_go:  jsr dd_chan
        ldx #c_cd-t_cmds
        jsr cb0
        jsr cbt
        jsr cb_nm
        jsr send
        jmp chk
dd_up:  lda #<up_go
        ldx #>up_go
        jmp dd_do
up_go:  jsr dd_chan
        ldx #c_cdup-t_cmds
        jsr sendt
        bcc :+
        ldx #c_cdd-t_cmds       ; (a drive that has only CD:..)
        jsr sendt
        bcc :+
        ldx #t_attop-t_msg2
        jsr msg2
        jmp abort
:       rts
dd_cp:  jsr dw_p1
        ldy #R_SIZE
        lda (p1),y
        sta ppnum
        lda #<cp_go
        ldx #>cp_go
        jmp dd_do
cp_go:  jsr dd_chan
        jsr cb0
        lda ppnum
        jsr pt_cpstr
        sta tt
        ldy #0
:       lda pt_cbuf,y
        jsr cbc
        iny
        cpy tt
        bcc :-
        jsr send
        jsr chk
        jmp dd_part

; kd_parts: the partitions, or back to the directory
kd_parts:
        lda dw_dos
        beq @no
        lda pparts
        beq @no
        lda dw_dos
        eor #3
        jmp dd_show
@no:    lda #<txt_nopart
        ldy #>txt_nopart
        jmp smsg

; RENAME, SCRATCH (RD: a folder), a new folder (MD:), each asked
dd_ren: lda #1
        jsr dd_ok
        bcs @r
        jsr dd_name1
        bcs @r
        ldx #15                 ; the old name kept
:       lda nm_buf,x
        sta nw_cn,x
        dex
        bpl :-
        lda nm_len
        sta on_len
        lda #<txt_rname
        ldy #>txt_rname
        jsr get_nm16
        bcs @r
        inc dw_stay
        lda #<rn_go
        ldx #>rn_go
        jmp dd_do
@r:     rts
rn_go:  jsr dd_chan
        lda #3
        ldx #dt_ren-dl_txt
        jsr dlg
        jsr dlg_dd
        jsr nm_swap
        jsr dlg_nl
        jsr dlg_nm
        jsr nm_swap
        jsr dlg_nl
        lda #<txt_becom
        ldy #>txt_becom
        jsr pr
        jsr dlg_nm
        lda #<btn_ren
        ldy #>btn_ren
        jsr dlg_ask
        cmp #'R'
        beq :+
        jmp ask_no
:       jsr cb0
        ldx #c_r0-t_cmds
        jsr cbt
        jsr cb_nm
        lda #'='
        jsr cbc
        jsr nm_swap
        jsr cb_nm
        jsr send
        jsr chk
        ldx #t_rend-t_msg2
        jmp msg2
; nm_swap: nm_buf, nm_len and nw_cn, on_len
nm_swap:
        ldx #15
:       lda nm_buf,x
        ldy nw_cn,x
        sta nw_cn,x
        tya
        sta nm_buf,x
        dex
        bpl :-
        lda nm_len
        ldx on_len
        sta on_len
        stx nm_len
        rts
; dlg_dd: a DOS drive's folder, for the question
dlg_dd: jsr dlg_dd0
        jmp dlg_disk
; dd_ok: carry clear in a directory (not the partitions), and PROFILE did
; not find that the drive has no such command (A its bit in pf_no)
dd_ok:
.if DU_PROFILE
        ldx cur
        and pf_no,x
        beq :+
        lda #<txt_nocmd
        ldy #>txt_nocmd
        jmp say_c
:
.endif
        lda dw_dos
        cmp #2
        bne :+
        lda #<txt_nopar
        ldy #>txt_nopar
        jmp say_c
:       clc
        rts

dd_scr: lda #2
        jsr dd_ok
        bcs @r
        jsr dd_name1
        bcs @r
        ldy #R_TYP
        lda (p1),y
        and #$0F
        sta sc_t
        inc dw_stay
        lda #<ds_go
        ldx #>ds_go
        jmp dd_do
@r:     rts
ds_go:  jsr dd_chan
        jsr dlg_dd0
        jsr dlg_scr
        lda sc_t
        cmp #6
        beq :+
        ldx #c_s-t_cmds
        jmp sc_send
:       ldx #c_rd-t_cmds        ; a folder: it must be empty
        jsr cb0
        jsr cbt
        jsr cb_nm
        jsr send
        jsr chk
        ldx #t_scrd-t_msg2
        jmp msg2
dlg_dd0:
        ldx #17
:       lda pcn,x
        sta cn,x
        dex
        bpl :-
        lda #1
        sta dn_ok
        rts

dd_md:  lda #4
        jsr dd_ok
        bcs @r
        lda #0
        sta nm_len
        lda #<txt_fold
        ldy #>txt_fold
        jsr get_nm16
        bcs @r
        inc dw_stay
        lda #<md_go
        ldx #>md_go
        jmp dd_do
@r:     rts
md_go:  jsr dd_chan
        lda #2
        ldx #dt_md-dl_txt
        jsr dlg
        jsr dlg_dd
        jsr dlg_nl
        jsr dlg_nm
        lda #<btn_md
        ldy #>btn_md
        jsr dlg_ask
        cmp #'F'
        beq :+
        jmp ask_no
:       jsr cb0
        ldx #c_md-t_cmds
        jsr cbt
        jsr cb_nm
        jsr send
        jsr chk
        ldx #t_made-t_msg2
        jmp msg2

; ---------------------------------------------------------------------------

        .segment "HICODE"       ; (after the undo copy the overlay is
                                ;  not there until act ends)
; dw_write_go: written (asked before): not done: the changes kept, said
dw_write_go:
        jsr log_clear
        lda #<dwr_go
        ldx #>dwr_go
        jsr act
        ror wa_c
        bpl @ok
        jsr ord_used
        jsr wa_keep
        jsr vw_build
        jsr dw_draw
        jmp wa_show
@ok:    lda #0
        sta dw_ch
        jmp wa_done
dwr_go: jsr prep
        jsr same_disk
        jsr same_dir
        jsr undo_keep
        lda dw_ord              ; (the order as it was: each entry at its
        bne :+                  ;  own place)
        jsr ord_id
:       jsr dir_save
        lda nbad
        beq :+
        ldx #t_vfail-t_msg2
        jsr msg2
        jmp abort
:       rts

; same_dir: the directory's blocks as when they were read, else stopped
same_dir:
        ldx #0
@b:     cpx nblk
        bcs @r
        stx bk
        lda dts_t,x
        sta bt
        lda dts_s,x
        sta bs
        lda #>BLK2
        jsr bp_set
        jsr rd_blk
        jsr chk
        lda #>BLK2
        jsr pg_sum
        ldx bk
        cmp sum_lo,x
        bne @no
        tya
        cmp sum_hi,x
        bne @no
        inx
        bne @b
@no:    ldx #t_dirch-t_msg2
        jsr msg2
        jmp abort
@r:     rts

sc_go:  jsr prep
        jsr same_disk
        jsr same_dir
        lda sc_p
        sta p1
        lda sc_p+1
        sta p1+1
        jsr dlg_scr
        jsr undo_keep
        jsr shut_dat
        ldx #c_s0-t_cmds
; sc_send: the command at t_cmds + X and the name, sent; none scratched:
; said
sc_send:
        jsr cb0
        jsr cbt
        jsr cb_nm
        jsr send
        jsr chk
        lda sbuf+19             ; 01,FILES SCRATCHED,01,00
        cmp #'0'
        bne :+
        lda sbuf+20
        cmp #'0'
        bne :+
        ldx #t_nosc-t_msg2
        jsr msg2
        jmp abort
:       ldx #t_scrd-t_msg2
        jmp msg2
; cb_nm: nm_buf appended to the command
cb_nm:  ldy #0
:       cpy nm_len
        bcs :+
        lda nm_buf,y
        jsr cbc
        iny
        bne :-
:       rts

        .segment "OVL"
db_key: .byte 'M', 'S', 'T', 'L', 'R', 'C', 'F', 'W', 'U', 'P'
db_off: .repeat NDB, i
        .byte i*8
        .endrep
db_kp:  .byte 1, 1, 1, 1, 1, 1, 1, 1, 1, 1
db_txt: .byte " MOVE   ", " SORT   ", " TYPE   ", " LOCK   ", " RENAME "
        .byte "SCRATCH ", " FOLDER ", " WRITE  ", " UNDO   ", " PARTS  "
dw_types: .byte "DELSEQPRGUSRRELCBMDIRPAR???"
nm_badc: .byte "*?,:="
NBADC = * - nm_badc
mn_types: .byte 3, 6
        fcode "SEQ"
        .byte 0
        fcode "PRG"
        .byte 0
        fcode "USR"
        .byte 0
mn_sort: .byte 4, 9
        fcode "NAME"
        .byte 0
        fcode "TYPE"
        .byte 0
        fcode "SIZE"
        .byte 0
        fcode "FOLDERS"
        .byte 0
txt_dwhd:   .byte "BLOCKS NAME", 0
txt_partof: .byte "PARTITIONS OF ", 0
txt_empty:  .byte "(NO FILES)", 0
txt_mving:  .byte "MOVING: CRSR, RETURN HERE, STOP BACK", 0
txt_chgs:   .byte " (W WRITES THEM)", 0
txt_dchgs:  .byte "CHANGES TO WRITE: ", 0
txt_ents:   .byte " ENTRIES", 0
txt_more:   .byte " (NOT ALL)", 0
txt_noord:  .byte "ONLY ON A 1541, 1571 OR 1581 DISK", 0
txt_notype: .byte "ONLY A SEQ, PRG OR USR FILE'S", 0
txt_rname:  .byte "NAME: ", 0
txt_fold:   .byte "FOLDER: ", 0
txt_badc:   .byte "* ? , : = CANNOT BE IN THE NAME", 0
txt_taken:  .byte "THERE IS ONE OF THAT NAME", 0
txt_dfull:  .byte "THE DIRECTORY IS FULL", 0
txt_nochg:  .byte "NOTHING CHANGED", 0
txt_open:   .byte "NOT CLOSED: VALIDATE REMOVES IT", 0
txt_locked: .byte "LOCKED: L UNLOCKS IT, W WRITES", 0
txt_two:    .byte "TWO OF THAT NAME: RENAME ONE", 0
txt_wfirst: .byte "WRITE THE CHANGES FIRST: W", 0
txt_gone:   .byte " GOES", 0
txt_rddir:  .byte "READING THE DIRECTORY", 0
txt_choose: .byte "CHOOSE A FILE OR A FOLDER FIRST", 0
txt_long:   .byte "ITS NAME IS TOO LONG FOR THIS", 0
txt_nopart: .byte "THIS DRIVE HAS NO PARTITIONS", 0
.if DU_PROFILE
txt_nocmd:  .byte "THE DRIVE HAS NO SUCH COMMAND", 0
.endif
txt_nopar:  .byte "GO INTO A PARTITION FIRST: RETURN", 0
btn_write:  .byte "^W_WRITE_ ^C_CANCEL_", 0
btn_wdc:    .byte "^W_WRITE_ ^D_DISCARD_ ^C_CANCEL_", 0
btn_scr:    .byte "^S_SCRATCH_ ^C_CANCEL_", 0
btn_ren:    .byte "^R_RENAME_ ^C_CANCEL_", 0
btn_md:     .byte "^F_FOLDER_ ^C_CANCEL_", 0

        .segment "BSS"
dw_dos:   .res 1
dw_stay:  .res 1                ; dw_new: the chosen row kept
dw_ch:    .res 1                ; the changes not written
dw_ord:   .res 1                ; the order changed too
dw_mv:    .res 1                ; 1: an entry picked up
mv_did:   .res 1
dw_ml:    .res 1                ; the pointer's row, which way it went
dw_md:    .res 1
mv_sep:   .res 1                ; its flags: a folder?
mv_was:   .res 2
dw_ent:   .res 2                ; the chosen entry
dw_fnd:   .res 1
dw_n:     .res 2
dw_full:  .res 1
dw_want:  .res 1
dw_r:     .res 1
dw_fl:    .res 1
dw_t:     .res 1
dw_c:     .res 1
dw_when:  .res 1
dw_mr:    .res 1
vsel:     .res 2
vtop:     .res 2
vend:     .res 2
vmax:     .res 2
vlast:    .res 2
vw_in:    .res 1
sb_m:     .res 2
sb_v:     .res 2
sb_r:     .res 2
sb_t:     .res 1
nc_p:     .res 2
nc_n:     .res 1
sc_p:     .res 2
sc_t:     .res 1
on_len:   .res 1
ppnum:    .res 1
ppnam:    .res 17
        .segment "BUFS"
VL:       .res 768
        .assert (>VL & $40) = 0, error, "VL's rows: bit 6 of ORD's place"
        .segment "CODE"
