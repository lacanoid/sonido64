; ===========================================================================
; diskutil_boot.inc - DISK UTILITY's BOOTBLOCK (docs/DISKUTIL.md; the user,
; 2026-12-29: "take autobooter stuff from old run64 project. you can then
; teach diskutil to write such bootblocks to disks"): run64's C128 boot
; loader (data/boot) on track 1, sectors 0 and 1 of the chosen disk. A C128
; then starts the disk by itself, a C64 with KICK64 too.
;
; B in the drives' window: the disk's first program; in the directory's:
; the chosen one. In the loader (its bytes): 7 the message, 5 characters:
; the program's name; 17 the mode: $40 C64, $00 C128, $80 C128 in 80
; columns; 18-20 background, text, border ($FF: as they are); 21 the
; file's name to a 0: ":*" the disk's first, else 12 characters at most.
; A program called RUN64 gets run64's own block as on our disks (the
; message RUN64, mode $00: KICK64 and PREFS know it by that); no other
; program gets that message.
;
; The box's part is in the overlay; bt_mark (after VALIDATE, UNDO) is not.
; ===========================================================================

BO_MSG  = 7
BO_CTL  = 17
BO_COLS = 18
BO_NAME = 21
BO_KEEP = $1A                   ; run64's: PREFS's 8 bytes
BO_NMAX = 12
BO_NCOL = 5

        .segment "CODE"         ; (the room there is before the font)
bo_s0:  .incbin "../boot/bootsect.128", 0, $B5
        .byte $4C, $09, $0C     ; (its JMP $0800, a BRK, ends in the monitor
        .incbin "../boot/bootsect.128", $B8, $D3-$B8    ; unless a SYS set $03:
                                ;  to where the BRK should lead, GO64GO)
BO_S0N = * - bo_s0
bo_s1:  .incbin "../boot/autostart64.128"

        .segment "OVL"

; k_boot: B: the first program of the disk; kd_boot: the chosen file
k_boot: jsr need_cbm
        bcs @r
        jsr bo_entok
        bcs @r
        lda #1                  ; (":*" as long as nothing is before it)
        sta bo_first
        jsr p1_first
@e:     beq @none
        jsr bo_used
        beq @nx
        jsr bo_prg
        beq bo_go
        lda #0
        sta bo_first
@nx:    jsr p1_next
        jmp @e
@none:  lda #<txt_noprg
        ldy #>txt_noprg
@say:   jmp smsg
@r:     rts
kd_boot:
        lda #<txt_wfirst
        ldy #>txt_wfirst
        ldx dw_ch
        bne @say
        jsr need_cbm
        bcs @r
        jsr dw_p1
        bcs @no
        jsr bo_prg
        bne @no
        lda #0
        sta bo_first
        jsr nm_p1
        jsr nm_chk
        bcc bo_go
@r:     rts
@no:    lda #<txt_choprg
        ldy #>txt_choprg
@say:   jmp smsg
; bo_go: the program at p1
bo_go:  jsr nm_p1
        jsr bo_uniq
        bcs @r
        ldy #R_TS
        lda (p1),y
        sta bo_ts
        iny
        lda (p1),y
        sta bo_ts+1
        lda #0
        sta bo_col
        jsr log_clear
        lda #<bo_act
        ldx #>bo_act
        jmp write_act
@r:     rts

; bo_entok: the entries read again when something went over them
bo_entok:
        lda ent_ok
        bne :+
        jsr read_panel
        jmp need_cbm
:       clc
        rts
; bo_used: Z clear when the entry p1 is one of the DOS's
bo_used:
        ldy #R_TYP
        lda (p1),y
        rts
; bo_prg: Z set when p1 is a closed PRG
bo_prg: ldy #R_TYP
        lda (p1),y
        and #$8F
        cmp #$82
        rts

; bo_uniq: a name longer than the block takes is cut, with a "*": carry
; set, and said, when that finds another file first
bo_uniq:
        lda bo_first
        bne @y
        lda nm_len
        cmp #BO_NMAX+1
        bcc @y
        lda p1
        pha
        lda p1+1
        pha
        jsr p1_first
@e:     jsr bo_used
        beq @nx
        ldx #0
        ldy #R_NAME
:       lda (p1),y
        cmp nm_buf,x
        bne @nx
        iny
        inx
        cpx #BO_NMAX-1
        bcc :-
        bcs @hit
@nx:    jsr p1_next
        bne @e                  ; (it is there: found at the latest then)
@hit:   ldx p1+1
        ldy p1
        pla
        sta p1+1
        pla
        sta p1
        cpy p1
        bne @no
        cpx p1+1
        beq @y
@no:    lda #<txt_nolong
        ldy #>txt_nolong
        jmp say_c
@y:     clc
        rts

; bo_act: (in act) the disk and its block looked at, asked, written
bo_act: jsr prep
        jsr same_disk
        lda bo_ts               ; the program's address: which machine's
        sta bt
        lda bo_ts+1
        sta bs
        jsr bo_rd2
        jsr chk
        ldx #0
        lda BLK2+3
        sta bo_la+1
        lda BLK2+2
        sta bo_la
        cmp #1
        bne :+
        lda bo_la+1
        cmp #$1C
        bne :+
        inx
:       stx bo_mode
        jsr rd_boot
        lda pboot
        beq bo_new
        lda #3                  ; one is there: a new one, or none
        ldx #dt_boot-dl_txt
        jsr dlg
        jsr dlg_disk
        dlgs "IT HAS A BOOTBLOCK:"
        jsr dlg_nl
        jsr pr_boot
        lda #<btn_bold
        ldy #>btn_bold
        jsr dlg_ask
        cmp #'N'
        beq bo_new
        cmp #'R'
        bne :+
        jmp bo_rem
:       jmp ask_no

; bo_new: is there room: 1,0 and 1,1 free, or the old block's
bo_new: jsr bo_at1
        jsr is_free
        bne @ok
        jsr bo_ours
        beq @ok
@used:  ldx #tb_used-tb_txt
        jsr bo_msg
        jmp abort
@ok:    lda pboot
        bne bo_box
        sta bs
        jsr is_free
        beq @used

; the box: M and L change it, W writes
bo_box: lda #5
        jsr bo_other
        bcc :+
        lda #6
:       ldx #dt_boot-dl_txt
        jsr dlg
        jsr dlg_disk
        jsr dlg_nl              ; what it starts
        lda #<txt_bst
        ldy #>txt_bst
        jsr pr
        jsr dlg_nm
        lda bo_first
        beq :+
        lda #<txt_bfst
        ldy #>txt_bfst
        jsr pr
:       jsr dlg_nl
        lda #<txt_bmod
        ldy #>txt_bmod
        jsr pr
        ldx bo_mode
        lda bo_mt,x
        jsr bo_pr
        jsr dlg_nl
        lda #<txt_bcol
        ldy #>txt_bcol
        jsr pr
        ldx bo_col
        lda bo_ct,x
        jsr bo_pr
        jsr bo_other
        bcc :+
        dlgs "NOT MADE FOR ITS ADDRESS: MAY FAIL"
:       lda bo_mode
        bne :+
        dlgs "FOR A C128, OR A C64 WITH KICK64"
        jmp :++
:       dlgs "FOR A C128"
:       lda #<btn_boot
        ldy #>btn_boot
        jsr dlg_ask
        ldx bo_mode
        cmp #'M'
        beq @m
        cmp #'W'
        beq bo_wr
        cmp #'L'
        beq :+
        jmp ask_no
:       ldx bo_col
        inx
        cpx #BO_NCOL
        bcc :+
        ldx #0
:       stx bo_col
@box:   jmp bo_box
@m:     inx
        cpx #3
        bcc :+
        ldx #0
:       stx bo_mode
        jmp @box

; bo_wr: the two blocks made in BLK and written, sector 1 first (a disk
; pulled out in between has no half block), then marked used
bo_wr:  ldx #0
:       lda bo_s1,x
        sta BLK2,x
        inx
        bne :-
        ldx #7                  ; (run64's block there: PREFS's bytes)
:       lda BLK+BO_KEEP,x
        sta sbuf+20,x
        dex
        bpl :-
        jsr bo_at1
        lda #>BLK2
        jsr bo_wv
        ldx #0
:       lda #0
        cpx #BO_S0N
        bcs :+
        lda bo_s0,x
:       sta BLK,x
        inx
        bne :--
        ldx bo_mode
        lda bo_ctl,x
        sta BLK+BO_CTL
        lda bo_col              ; the colours: 3 a set
        asl a
        adc bo_col
        tay
        ldx #0
:       lda bo_cols,y
        sta BLK+BO_COLS,x
        iny
        inx
        cpx #3
        bcc :-
        ldx #0                  ; the message
:       lda #' '
        cpx nm_len
        bcs :+
        lda nm_buf,x
:       sta BLK+BO_MSG,x
        inx
        cpx #5
        bcc :--
        jsr bo_is64
        bne @name
        lda nm_len              ; "RUN64" itself, or only its start
        cmp #5
        beq :+
        lda #'.'
        sta BLK+BO_MSG+4
        bne @name
:       ldy bo_mode
        bne :+
        sty BLK+BO_CTL          ; (as on our disks)
:       lda bo_first
        beq @name
        lda pboot
        cmp #2
        bne @name
        ldx #7
:       lda sbuf+20,x
        sta BLK+BO_KEEP,x
        dex
        bpl :-
@name:  lda bo_first            ; the name (":*" is there)
        bne @w
        ldx #0
:       lda nm_buf,x
        sta BLK+BO_NAME,x
        inx
        cpx nm_len
        bcs :+
        cpx #BO_NMAX
        bcc :-
        lda #'*'                ; (longer: cut)
        sta BLK+BO_NAME+BO_NMAX-1
:       lda #0
        sta BLK+BO_NAME,x
@w:     lda #0
        sta bs
        lda #>BLK
        jsr bo_wv
        lda #1
        sta pbn
        jsr bt_mark
        ldx #tb_done-tb_txt
        ; (falls into bo_msg)
bo_msg: lda tb_txt,x
        beq :+
        jsr out
        inx
        bne bo_msg
:       rts

; bo_is64: Z set when the message in BLK is RUN64
bo_is64:
        ldx #4
:       lda BLK+BO_MSG,x
        cmp bo_s0+BO_MSG,x
        bne :+
        dex
        bpl :-
        lda #0
:       rts

; bo_wv: page A written to 1,bs, read again and compared
bo_wv:  pha
        jsr bp_set
        jsr wr_blk
        jsr chk
        lda #>ORD2              ; (free: no order is made here)
        jsr bp_set
        jsr rd_blk
        jsr chk
        pla
        sta cp+1
        ldy #0
        sty cp
:       lda (cp),y
        cmp (bp),y
        bne @vf
        iny
        bne :-
        rts
@vf:    ldx #t_vfail-t_msg2
        jsr msg2
        jmp abort

; bo_at1: block 1,1; bo_rd2: block bt, bs into BLK2
bo_at1: lda #1
        sta bt
        sta bs
        rts
bo_rd2: lda #>BLK2
        jsr bp_set
        jmp rd_blk
; bo_ours: Z set when 1,1 is run64's second block
bo_ours:
        jsr bo_at1
        jsr bo_rd2
        bcs @n
        ldx #0
:       lda BLK2,x
        cmp bo_s1,x
        bne @n
        inx
        bne :-
        rts
@n:     lda #1
        rts

; bo_other: carry set when the program's address is not the mode's
bo_other:
        pha
        lda bo_mode
        beq :+
        lda #$1C-$08
:       clc
        adc #$08
        eor bo_la+1
        sta tmp
        lda bo_la
        eor #1
        ora tmp
        cmp #1
        pla
        rts

; bo_rem: REMOVE: 1,0 empty; it and (run64's) 1,1 free again, unless a
; file was made to hold them
bo_rem: jsr bo_ours             ; (BLK2: read before 1,0 goes)
        php
        ldx #0
        txa
:       sta BLK,x
        inx
        bne :-
        stx bs
        lda #>BLK
        jsr bo_wv
        jsr p1_first
@e:     beq @free
        jsr bo_used
        beq :+
        ldy #R_TS
        lda (p1),y
        cmp #1
        bne :+
        iny
        lda (p1),y
        cmp #2
        bcc @held
:       jsr p1_next
        jmp @e
@held:  plp
        jmp @done
@free:  ldx #0
        plp
        bne :+
        inx
:       stx pbn
        ldx #c_bf-t_cmds
        jsr bt_all
@done:  ldx #tb_gone-tb_txt
        jmp bo_msg

; bo_pr: the text at bo_txt + A, lit
bo_pr:  ldx #COL_SEL
        stx pcol
        ldy #>bo_txt
        clc
        adc #<bo_txt
        bcc :+
        iny
:       jsr pr
        jmp paper

        .segment "HICODE"
; bt_mark: the boot block's sectors 1,0 to 1,pbn marked used (B-A; one that
; is already: the drive's answer 65 is not asked); bt_all: with the command
; at t_cmds + X
bt_mark:
        ldx #c_ba-t_cmds
bt_all: stx bo_cmd
        jsr shut_dat
        jsr open_dat
@l:     jsr cb0
        ldx bo_cmd
        jsr cbt
        lda pbn
        jsr cbd
        jsr send
        dec pbn
        bpl @l
        jsr shut_dat
        ldx #c_i0-t_cmds
        jsr sendt
        jmp chk

        .segment "RODATA"
txt_noprg:  .byte "NO PROGRAM ON THIS DISK", 0
txt_choprg: .byte "CHOOSE A PROGRAM (PRG)", 0
txt_nolong: .byte "NAME TOO LONG, ANOTHER STARTS SO", 0
txt_bst:    .byte "STARTS ", 0
txt_bfst:   .byte " (FIRST)", 0
txt_bmod:   .byte "MODE     ", 0
txt_bcol:   .byte "LOOK     ", 0
btn_bold:   .byte "^N_NEW_ ^R_REMOVE_ ^C_CANCEL_", 0
btn_boot:   .byte "^M_MODE_ ^L_LOOK_ ^W_WRITE_ ^C_CANCEL_", 0
bo_ctl:     .byte $40, $00, $80
bo_cols:    .byte $FF, $FF, $FF, 6, 1, 6, 0, 1, 0, 0, 5, 0, 1, 0, 15
bo_mt:      .byte bm0-bo_txt, bm1-bo_txt, bm2-bo_txt
bo_ct:      .byte bc0-bo_txt, bc1-bo_txt, bc2-bo_txt, bc3-bo_txt, bc4-bo_txt
bo_txt:
bm0:        .byte "C64", 0
bm1:        .byte "C128", 0
bm2:        .byte "C128, 80 COLUMNS", 0
bc0:        .byte "AS THEY ARE", 0
bc1:        .byte "WHITE ON BLUE", 0
bc2:        .byte "WHITE ON BLACK", 0
bc3:        .byte "GREEN ON BLACK", 0
bc4:        .byte "BLACK ON WHITE", 0
tb_txt:
tb_used:    .byte "?TRACK 1 IS USED BY A FILE", $0D, 0
tb_done:    .byte "BOOTBLOCK WRITTEN", $0D, 0
tb_gone:    .byte "BOOTBLOCK REMOVED", $0D, 0
        .segment "CODE"
