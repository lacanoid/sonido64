; ===========================================================================
; diskutil_prof.inc - DISK UTILITY's PROFILE (docs/DISKUTIL.md; the user,
; 2026-12-25: "this could contain profile stuff (as a build option, build
; it for now), which shows which commands the drive understands."): the
; commands, a line each, YES, NO or ? for the chosen drive. Built with
; DU_PROFILE = 1; in the overlay.
;
; Three ways to tell, by what is safe: the kind (pf_kinds: drive_id.inc
; knows a 1541's DOS by its ROM: nothing to ask; N0: and V only so); asked
; at once when it only reads (U1, B-P, M-R, G-P, $=T, T-RA: dupcore's send
; and st_get, parts.inc, fdir.inc); MORE, asked first, for what writes
; or resets (a file and a folder made, tried and removed, then UI).
; ===========================================================================

PF_N = 19                       ; the lines, rows 2-20
PF_ROW = 2
        .enum                   ; their order (pf_txt, pf_kinds)
        PI_U1
        PI_BP
        PI_MR
        PI_UI
        PI_ST                   ; $=T
        PI_SP                   ; $=P
        PI_GP
        PI_CP
        PI_CD
        PI_MD
        PI_R
        PI_S
        PI_C
        PI_N
        PI_V
        PI_SL                   ; /0:
        PI_TR
        PI_LN
        PI_JD
        .endenum

        .segment "OVL"

k_prof: jsr need_disk
        ldx cur
        lda dr_kind,x
        bne :+
        jmp need_say            ; (NO DRIVE)
:       lda #2
        sta wmode
        jsr pf_known
        jsr pf_draw
        lda #<txt_pfask
        ldy #>txt_pfask
        jsr smsg_now
        jsr log_clear
        lda #<pf_go
        ldx #>pf_go
        jsr act
pf_told:
        lda pf_res+PI_U1        ; what the rest of the app goes by
        ldx cur
        cmp pf_u1,x
        beq :+
        sta pf_u1,x
        inc pf_re
:       lda #0                  ; R:, S:, MD: that it does not have
        ldy pf_res+PI_R
        cpy #2
        bne :+
        ora #1
:       ldy pf_res+PI_S
        cpy #2
        bne :+
        ora #2
:       ldy pf_res+PI_MD
        cpy #2
        bne :+
        ora #4
:       sta pf_no,x
        jsr pf_draw
        jmp pf_stat

pf_back:
        lda #0
        sta wmode
        jsr draw_screen
        lda pf_re
        beq :+
        lda #0
        sta pf_re
        jmp read_panel
:       rts

; pf_known: what its kind tells: pf_res, 0 ?, 1 yes, 2 no
pf_known:
        ldx cur
        ldy dr_kind,x
        lda #<(pf_kinds-PF_N)
        sta cp
        lda #>(pf_kinds-PF_N)
        sta cp+1
:       lda cp
        clc
        adc #PF_N
        sta cp
        bcc :+
        inc cp+1
:       dey
        bne :--
        ldy #PF_N-1
:       lda (cp),y
        ldx #1
        cmp #'Y'
        beq :+
        inx
        cmp #'N'
        beq :+
        ldx #0
:       txa
        sta pf_res,y
        dey
        bpl :--
        ldx cur                 ; JiffyDOS: its own message says so
        lda dr_off,x
        tay
        lda dr_len,x
        beq @r
        sta tt
@j:     lda dr_txt,y
        cmp #'J'
        bne @n
        lda dr_txt+1,y
        cmp #'I'
        bne @n
        lda dr_txt+2,y
        cmp #'F'
        bne @n
        lda #1
        sta pf_res+PI_JD
        rts
@n:     iny
        dec tt
        bne @j
@r:     rts

; pf_go: the questions that only read
pf_go:  jsr dd_chan
        lda #0                  ; U1 of 1,0 and B-P, on a "#" channel
        sta dc_dch
        lda #'#'
        sta obuf
        lda #1
        sta obl
        lda c_dat
        ldx c_drv
        ldy c_cmd
        jsr f_open
        bcc @blk
        lda #2                  ; (no channel to a block's buffer)
        sta pf_res+PI_U1
        sta pf_res+PI_BP
        bne @mr
@blk:   jsr cb_bp
        ldx #PI_BP
        jsr pf_send
        lda #1
        sta bt
        lda #0
        sta bs
        lda #'1'
        jsr cb_u
        ldx #PI_U1
        jsr pf_send
        lda pf_res+PI_U1        ; (yes: are there 256 bytes?)
        cmp #1
        bne :+
        ldx c_dat
        jsr CHKIN
        jsr CHRIN
        lda STATUS
        pha
        jsr CLRCHN
        pla
        beq :+
        lda #2
        sta pf_res+PI_U1
:       lda pf_res+PI_U1        ; (no blocks: no places in them)
        cmp #2
        bne :+
        sta pf_res+PI_BP
:       jsr shut_dat
@mr:    jsr cb0                 ; M-R: 2 bytes at $FFFE
        ldx #c_mr-pf_cmds
        jsr pf_cbt
        lda #$FE
        jsr cbc
        lda #$FF
        jsr cbc
        lda #2
        jsr cbc
        jsr send
        ldx #PI_MR
        jsr pf_raw
        ldx #c_tr-pf_cmds       ; T-RA: the clock
        jsr pf_sendt
        ldx #PI_TR
        jsr pf_raw
        jsr dd_part             ; G-P; $=P and CP come with it
        ldx pparts
        lda #2
        cpx #1
        bne :+
        lda #1
:       ldx pf_res+PI_GP        ; (known to have it, not in one now: as is)
        bne :+
        sta pf_res+PI_GP
        sta pf_res+PI_SP
        sta pf_res+PI_CP
:       ldx cur                 ; the directory: $=T's times, a long name
        lda dr_kind,x
        cmp #DK_1541
        bcc @dir
        cmp #DK_1581+1
        bcc @r
@dir:   lda pstate              ; (no disk in it: not asked)
        cmp #3
        beq @r
        lda pf_res+PI_ST
        bne @ln
        lda #3
        ldx #<pf_dirt
        ldy #>pf_dirt
        jsr pf_dir
        lda pf_f                ; (no files: not known)
        beq @ln
        ldx #1
        lda pf_t
        bne :+
        inx
:       stx pf_res+PI_ST
@ln:    lda #1
        ldx #<txt_dir
        ldy #>txt_dir
        jsr pf_dir
        lda pf_l
        beq @r
        lda #1
        sta pf_res+PI_LN
@r:     rts

; pf_dir: the directory of A letters at X/Y read: pf_f its files (1:
; some), pf_l one's name longer than 16, pf_t a line with a date's "/"
; and a time's ":" after the name
pf_dir: pha
        lda #0
        sta pf_f
        sta pf_l
        sta pf_t
        lda udrv
        sta fdr_fcb+FC_DEV
        pla
        jsr fdr_open
        bcs @end
@l:     jsr STOP
        bne :+
        jmp stopped
:       jsr fdr_next
        bcs @end
        lda fdr_rec+DE_KIND
        bne @l
        lda #1
        sta pf_f
        lda fdr_rec+DE_NLEN
        cmp #17
        bcc :+
        lda #1
        sta pf_l
:       ldy #4                  ; past the name's two quotes
        ldx #2
@q:     lda fdr_line,y
        beq @l
        iny
        cmp #'"'
        bne @q
        dex
        bne @q
@s:     lda fdr_line,y
        beq @l
        iny
        cmp #'/'
        bne :+
        ldx #1
:       cmp #':'
        bne @s
        txa
        beq @s
        sta pf_t
        bne @l
@end:   jsr fdr_close
        ldx c_cmd
        jmp st_get

; pf_sendt, pf_cbt: as dupcore's, from pf_cmds
pf_sendt:
        jsr cb0
        jsr pf_cbt
        jmp send
pf_cbt: lda pf_cmds,x
        beq :+
        stx tmp3
        jsr cbc
        ldx tmp3
        inx
        bne pf_cbt
:       rts

; pf_send: the command (cbuf) sent, its answer as line X's: 30-34 no,
; under 20 yes, others (no disk, a read error) not known; carry clear: yes
pf_send:
        stx pf_i
        jsr send
        ldx pf_i
; pf_ans: the answer in sbuf as line X's
pf_ans: ldy #0
        lda slen
        beq @s
        lda sbuf
        cmp #'2'
        bcc @y
        cmp #'3'
        bne @s
        lda sbuf+1
        cmp #'5'
        bcs @s
        ldy #2
        bne @s
@y:     iny
@s:     tya
        sta pf_res,x
        cmp #1
        beq :+
        sec
        rts
:       clc
        rts
; pf_raw: an answer of bytes (M-R, T-RA): no when it is a message (nn,)
pf_raw: ldy #0
        lda slen
        beq @s
        iny
        cmp #4
        bcc @s
        lda sbuf+2
        cmp #','
        bne @s
        iny
@s:     tya
        sta pf_res,x
        rts

; ---------------------------------------------------------------------------
; MORE: what writes, on a drive its kind does not tell all about; asked

pf_more:
        lda pstate              ; (a CBM disk: nothing to try)
        cmp #2
        beq :+
        lda #<txt_pfall
        ldy #>txt_pfall
        jmp smsg
:       jsr log_clear
        lda #<pm_go
        ldx #>pm_go
        jsr act
        ror wa_c
        lda wa_x
        beq :+
        jsr pf_draw
        lda #<txt_cancel
        ldy #>txt_cancel
        jmp smsg
:       inc pf_re
        jsr wa_keep
        jsr pf_told
        jsr lg_lines            ; (something said: shown)
        beq :+
        jmp wa_show
:       rts

pm_go:  jsr dd_chan
        lda #5
        ldx #dt_prof-dl_txt
        jsr dlg
        jsr dlg_dd
        dlgs "MAKES A SMALL FILE AND A FOLDER,"
        dlgs "TRIES R: C: S: CD ON THEM, REMOVES"
        dlgs "THEM. THEN UI RESETS THE DRIVE: IT"
        dlgs "MAY BE AT ITS TOP FOLDER AFTER THIS"
        lda #<btn_more
        ldy #>btn_more
        jsr dlg_ask
        cmp #'M'
        beq :+
        jmp ask_no
:       ldx #c_wf-pf_cmds       ; the file, written
        jsr pm_file
        bcc :+
        jsr pr_st
        jmp abort
:       ldx #c_ren-pf_cmds      ; R: to .TM2, C: back to .TMP, S: each
        jsr pf_cbx
        ldx #PI_R
        jsr pf_send
        ldx #c_cpy-pf_cmds
        jsr pf_cbx
        ldx #PI_C
        jsr pf_send
        ldx #c_sc2-pf_cmds
        jsr pf_sendt
        ldx #c_scr-pf_cmds
        jsr pf_cbx
        ldx #PI_S
        jsr pf_send
        lda pf_res+PI_LN        ; a name of 21, looked for in the list
        bne @md
        ldx #c_wl-pf_cmds
        jsr pm_file
        bcs @md
        lda #1
        ldx #<txt_dir
        ldy #>txt_dir
        jsr pf_dir
        ldx #2
        lda pf_l
        beq :+
        dex
:       stx pf_res+PI_LN
        ldx #c_sl-pf_cmds       ; (cut at 16 by a drive that has no more:
        jsr pf_cbx              ;  by that name too)
        jsr send
        ldx #c_sl-pf_cmds
        jsr pf_cbx
        lda #2+16
        sta cbl
        jsr send
@md:    ldx #c_mdp-pf_cmds      ; the folder: made, into it, out, removed
        jsr pf_cbx
        ldx #PI_MD
        jsr pf_send
        bcs @ui
        ldx #c_cdp-pf_cmds
        jsr pf_cbx
        ldx #PI_CD
        jsr pf_send
        bcs @rd
        ldx #c_cdup-t_cmds
        jsr sendt
        bcc @rd
        ldx #c_cdd-t_cmds
        jsr sendt
@rd:    ldx #c_rdp-pf_cmds
        jsr pf_sendt
        bcc @ui
        jsr pr_st               ; (it stays: said)
@ui:    ldx #c_ui-pf_cmds
        jsr pf_cbx
        jsr send
        ldx #PI_UI
        lda sbuf                ; (73, its name: yes)
        cmp #'7'
        bne :+
        lda #1
        sta pf_res,x
        rts
:       jmp pf_ans
; pf_cbx: the command at pf_cmds + X into cbuf
pf_cbx: jsr cb0
        jmp pf_cbt
; pm_file: the file named at pf_cmds + X written, some bytes; carry set:
; not (the answer in sbuf)
pm_file:
        jsr pf_cbx              ; (its name through cbuf)
        lda cbl
        ldx #<cbuf
        ldy #>cbuf
        jsr SETNAM
        lda #LF_DAT2
        ldx udrv
        tay
        jsr SETLFS
        jsr OPEN
        ldx c_cmd
        jsr st_get
        bcs @c
        ldx #LF_DAT2
        jsr CHKOUT
        lda #'P'
        jsr CHROUT
        lda #$0D
        jsr CHROUT
        jsr CLRCHN
        lda #LF_DAT2
        jsr CLOSE
        ldx c_cmd
        jmp st_get
@c:     lda #LF_DAT2
        jsr CLOSE
        sec
        rts

; ---------------------------------------------------------------------------
; SAVE: the profile as a text file on the drive we came from, asked

pf_save:
        jsr log_clear
        lda udrv
        sta pf_d
        lda ld_drive
        sta udrv
        lda #<ps_go
        ldx #>ps_go
        jsr act
        ror wa_c
        lda pf_d
        sta udrv
        inc pf_re               ; (pcn is the other disk's)
        jsr pf_draw
        lda wa_x
        beq :+
        lda #<txt_cancel
        ldy #>txt_cancel
        jmp smsg
:       jsr wa_keep
        jmp wa_show
ps_go:  jsr dd_chan
        lda #txt_dir_len        ; that disk's name, for the question
        ldx #<txt_dir
        ldy #>txt_dir
        jsr dd_open
        jsr fdr_next
        bcs :+
        jsr dd_name
:       jsr dd_shut
        lda #2
        ldx #dt_save-dl_txt
        jsr dlg
        jsr dlg_dd
        dlgs "A TEXT FILE, PROFILE.TXT, IS WRITTEN"
        lda #<btn_save
        ldy #>btn_save
        jsr dlg_ask
        cmp #'S'
        beq :+
        jmp ask_no
:       ldx #c_sf-pf_cmds
        jsr pf_cbx
        lda cbl
        ldx #<cbuf
        ldy #>cbuf
        jsr SETNAM
        lda #LF_DAT2
        ldx udrv
        tay
        jsr SETLFS
        jsr OPEN
        ldx c_cmd
        jsr st_get
        jsr chk
        ldx #LF_DAT2
        jsr CHKOUT
        ldy #0                  ; DRIVE 10: its message
:       lda txt_pfh,y
        beq :+
        jsr CHROUT
        iny
        bne :-
:       ldx pf_d
        lda #'1'
        cpx #10
        bcc :+
        jsr CHROUT
:       lda dl_num-8,x
        jsr CHROUT
        lda #' '
        jsr CHROUT
        ldx cur
        ldy dr_off,x
        lda dr_len,x
        sta tt
        beq @n
:       lda dr_txt,y
        jsr CHROUT
        iny
        dec tt
        bne :-
@n:     lda #$0D
        jsr CHROUT
        lda #0
        sta pf_i
@l:     jsr pf_line             ; cp its text, 32 characters
        ldy #0
:       lda (cp),y
        jsr CHROUT
        iny
        cpy #PF_W
        bcc :-
        ldx pf_i
        ldy pf_res,x
        ldx pf_ayn,y
:       lda txt_ayn,x
        beq :+
        jsr CHROUT
        inx
        bne :-
:       lda #$0D
        jsr CHROUT
        inc pf_i
        lda pf_i
        cmp #PF_N
        bcc @l
        jsr CLRCHN
        lda #LF_DAT2
        jsr CLOSE
        ldx c_cmd
        jsr st_get
        jsr chk
        ldx #t_saved-t_msg2
        jmp msg2

; ---------------------------------------------------------------------------
; The window

PF_W = 30                       ; a line's text
; pf_line: cp the text of line pf_i
pf_line:
        lda #<pf_txt
        sta cp
        lda #>pf_txt
        sta cp+1
        ldx pf_i
        beq @r
:       lda cp
        clc
        adc #PF_W
        sta cp
        bcc :+
        inc cp+1
:       dex
        bne :--
@r:     rts

pf_draw:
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
        ldx #HEAD_ROW           ; 10: its message
        ldy #9
        jsr at
        lda udrv
        jsr pdec8
        lda #':'
        jsr putch
        lda #' '
        jsr putch
        ldx cur
        ldy dr_off,x
        lda dr_len,x
        sta tt
        beq @l0
:       lda dr_txt,y
        jsr putch
        iny
        dec tt
        bne :-
@l0:    lda #0
        sta pf_i
@l:     lda pf_i
        clc
        adc #PF_ROW
        tax
        ldy #1
        jsr at
        jsr paper
        jsr pf_line
        ldy #0
:       lda (cp),y
        jsr putch
        iny
        cpy #PF_W
        bcc :-
        ldx pf_i
        ldy pf_res,x
        lda pf_cols,y
        sta pcol
        ldx pf_ayn,y
        lda #' '
        jsr putch
:       lda txt_ayn,x
        beq :+
        jsr putch
        inx
        bne :-
:       lda #' '
        jsr putch
        inc pf_i
        lda pf_i
        cmp #PF_N
        bcc @l
        ldx #39                 ; the buttons (as the boxes': btns)
        lda #0
        sta fm_quick
:       sta ask_key,x
        dex
        bpl :-
        ldx #$FF
        stx dl_f
        ldx #BAR2_ROW
        ldy #1
        jsr at
        lda #<btn_prof
        ldy #>btn_prof
        ldx pstate
        cpx #2
        beq :+
        lda #<btn_prof1         ; (nothing more to try)
        ldy #>btn_prof1
:       jsr btns
pf_stat:
        lda #0
        sta msg_t
        jsr clear_status
        ldx #STA_ROW
        ldy #1
        jsr at
        lda #<txt_pfhint
        ldy #>txt_pfhint
        ldx pstate
        cpx #2
        beq :+
        lda #<txt_pfhin1
        ldy #>txt_pfhin1
:       jmp pr

; pf_click: a click at A the row, X the column: carry set, A its key
pf_click:
        cmp #BAR2_ROW
        bne :+
        lda ask_key,x
        beq :+
        sec
        rts
:       clc
        rts

; the lines: PF_W each; pf_kinds: a kind's answers (DK_OTHER on), Y N ?
;             1234567890123456789012345678901234
pf_txt: .byte "U1     READ A BLOCK           "
        .byte "B-P    A PLACE IN A BLOCK     "
        .byte "M-R    READ ITS MEMORY        "
        .byte "UI     RESET, SAY ITS NAME    "
        .byte "$=T    LIST WITH DATES        "
        .byte "$=P    LIST ITS PARTITIONS    "
        .byte "G-P    WHICH PARTITION        "
        .byte "CP     GO TO A PARTITION      "
        .byte "CD     GO INTO A FOLDER       "
        .byte "MD RD  MAKE, REMOVE A FOLDER  "
        .byte "R:     RENAME A FILE          "
        .byte "S:     SCRATCH A FILE         "
        .byte "C:     COPY A FILE            "
        .byte "N0:    FORMAT (NOT TRIED)     "
        .byte "V      VALIDATE (NOT TRIED)   "
        .byte "/0:    1581 PARTITIONS        "
        .byte "T-RA   ITS CLOCK              "
        .byte "NAMES  LONGER THAN 16         "
        .byte "JIFFY  JIFFYDOS IN THE DRIVE  "
        .assert * - pf_txt = PF_N*PF_W, error, "pf_txt"
pf_kinds:
;              U1 B-P M-R UI $=T $=P G-P CP CD MD R S C N V / T-RA LONG JIFFY
        .byte "???????????????????"     ; DK_OTHER
        .byte "???YNNNNNNYYYYYN?N?"     ; 1541
        .byte "???YNNNNNNYYYYYN?N?"     ; 1571
        .byte "???YNNNNNNYYYYYY?N?"     ; 1581
        .byte "???YYYYYYYYYY?N??YY"     ; sd2iec
        .byte "???YYYYYYYYYYYY??NY"     ; CMD FD
        .byte "???YYYYYYYYYYYY??NY"     ; CMD HD
        .byte "?????YYYYY?????????"     ; the Ultimate's (INSTALL.md)
        .assert * - pf_kinds = 8*PF_N, error, "pf_kinds"
pf_cols: .byte COL_KEY, COL_ON, COL_BTN
pf_ayn: .byte 0, 4, 8
txt_ayn: .byte "?  ", 0, "YES", 0, "NO ", 0
txt_pfask:  .byte "ASKING THE DRIVE (READING ONLY)", 0
txt_pfall:  .byte "ITS KIND TELLS ALL THE REST", 0
txt_pfhint: .byte "? NOT KNOWN: MORE TRIES THEM, ASKED", 0
txt_pfhin1: .byte "? NOT KNOWN", 0
txt_pfh:    .byte "DRIVE ", 0
btn_prof:   .byte "^M_MORE_ ^S_SAVE_", 0
btn_prof1:  .byte "^S_SAVE_", 0
btn_more:   .byte "^M_MORE_ ^C_CANCEL_", 0
btn_save:   .byte "^S_SAVE_ ^C_CANCEL_", 0
pf_dirt:    .byte "$=T"
pf_cmds:
c_mr:   .byte "M-R", 0
c_tr:   .byte "T-RA", 0
c_wf:   .byte "PROFILE.TMP,S,W", 0
c_ren:  .byte "R:PROFILE.TM2=PROFILE.TMP", 0
c_cpy:  .byte "C:PROFILE.TMP=PROFILE.TM2", 0
c_sc2:  .byte "S:PROFILE.TM2", 0
c_scr:  .byte "S:PROFILE.TMP", 0
c_wl:   .byte "PROFILE-LONG-NAME.TMP,S,W", 0
c_sl:   .byte "S:PROFILE-LONG-NAME.TMP", 0
c_mdp:  .byte "MD:PROFILE.DIR", 0
c_cdp:  .byte "CD:PROFILE.DIR", 0
c_rdp:  .byte "RD:PROFILE.DIR", 0
c_ui:   .byte "UI", 0
c_sf:   .byte "PROFILE.TXT,S,W", 0
        .assert * - pf_cmds < 256, error, "pf_cmds"

        .segment "BSS"
pf_res: .res PF_N               ; each line's: 0 ?, 1 yes, 2 no
pf_i:   .res 1
pf_f:   .res 1
pf_l:   .res 1
pf_t:   .res 1
pf_d:   .res 1
pf_re:  .res 1                  ; the disk is to be read again after it
pf_no:  .res NDRV               ; bits: no R: (1), S: (2), MD: (4)
        .segment "CODE"
