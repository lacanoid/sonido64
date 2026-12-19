; ===========================================================================
; DUP - the disk tool (docs/DUP.md): the directory and the blocks, as pip
; (docs/PIP.md) is the file tool. Named after RT-11's Device Utility
; Program (the user, 2026-12-13: "call the disk tool DUP").
;
;   DUP                    a loop at DUP>, a verb a line, RETURN alone ends it
;   DUP INFO               the disk's name and ID, its kind and DOS, blocks
;                          free, directory blocks, entries free
;   DUP CHECK              the directory's chain, the BAM, two entries on
;                          the same blocks (nothing written)
;   DUP BLOCK T S          a block in hex and characters, 8 bytes a line
;   DUP SORT [/N /T /S /A] the directory sorted by name, type or size, in
;                          each fake folder; /A the folders too
;   DUP MOVE PAT TO FOLDER (or BEFORE NAME, AFTER NAME) entries moved
;   DUP FOLDER NAME [AFTER NAME]  a new separator, ----NAME----
;   DUP TYPE PAT PRG|SEQ|USR, LOCK PAT, UNLOCK PAT   an entry's type byte
;   DUP LABEL "NAME,ID"    the disk renamed (the header block)
;   DUP NEW "NAME,ID"      formats, DUP VALIDATE, INIT
;   DUP SCRATCH PAT, RENAME OLD [TO] NEW
;   DUP DRIVE              the drive's DOS (UI: it is reset)
;   DUP @[N:][COMMAND]     the drive's answer, or a command sent to it
;   DUP UNDO [N]           the undo copy written back (the REU, DU.UNDO)
;
; N: before a word (or alone) chooses the drive; else DUP's own (FA, 8 if
; lower). Every verb that writes asks first, naming the drive and the
; disk ("SORT DRIVE 9, "NAME" ID? (Y/N)"; ask, confirm); /F (force): no
; question. The error channel is
; read after every command; an error is shown and the verb ends. The
; directory's blocks are read by U1 into ENT, each block's 8 entries in
; place; a new order is a list of entries (ORD), written back by B-P and
; U2 into the same blocks, only those that changed, each read again and
; compared, then I0. RUN/STOP is not looked at while it writes. The
; engine is common/dupcore.inc (DISK UTILITY's too); before a write it
; keeps the directory's track in the REU (the undo copy, xdos64's rx_put).
; ===========================================================================

        .include "sys.inc"
        .include "proginfo.inc"
ULT_XDOS = 1                    ; (xcall: rx_put, rx_get: the undo copy)
        .include "ultapi.inc"

.define DUP_VERSION "0.05"

HDR    = $3000                  ; the header block (1541: 18,0; 1581: 40,0)
BAM    = $3100                  ; the BAM, 2 blocks (1541: 18,0 again;
                                ;  1571: 18,0, 53,0; 1581: 40,1, 40,2)
BLK    = $3300                  ; a block built or read
BLK2   = $3400                  ; read back, to compare
ORD    = $3500                  ; the order: 2 bytes an entry (296)
ORD2   = $3800                  ; a new order made
ENT    = $3B00                  ; the directory's blocks, as read (37)
UB     = $6000                  ; the undo copy (41 pages, to $88FF)
RB     = ORD                    ; UNDO: the copy to write (41, to $5DFF)

LF_DAT  = 2                     ; the data channel "#" (its secondary too)
LF_DAT2 = 3                     ;  (a second drive's: later)
LF_CMD  = 15                    ; the command channels
LF_CMD2 = 14


        .segment "ZEROPAGE"
bp:     .res 2                  ; a block's buffer
p1:     .res 2                  ; entries
p2:     .res 2
np:     .res 2                  ; a name (fakedir.inc's FD_P); the BAM
FD_P = np
        .segment "ZPX": zeropage
op:     .res 2                  ; in ORD
oq:     .res 2

        .segment "LOADADDR"
        .word $0801

        .segment "EXEHDR"
        prog_info "+PNCEIODATKLH #T", "VERB,NAME,TO,/A,/F,/N,/S,/T"

        .segment "CODE"

start:  tsx
        stx sp_save
        lda #0
        sta uo_said
        lda FA                  ; the drive DUP came from (8 if lower)
        cmp #8
        bcs :+
        lda #8
:       sta drive
        lda BUF                 ; a token: run from BASIC, the loop
        bmi repl
        jsr do_line
        bne quit                ; (Z set: no arguments)
        .include "repl.inc"     ; repl: DUP>, a line, do_line; quit

        .include "args.inc"     ; args_mask, args_word, arg_test

; ---------------------------------------------------------------------------
; do_line: the line in BUF from COUNT. Z set when it has no words.
; abort comes back from it, from any depth, the channels closed

do_line:
        tsx
        stx cmd_sp
        lda #0
        sta nw
        sta col
        lda drive
        sta udrv
        jsr args_mask           ; the switches
        ldy COUNT
        jsr ag_sp
        cmp #'@'                ; @: the drive's command channel
        bne @w
        iny
        sty raw
        jsr v_raw
        jmp done
@w:     jsr args_word           ; the words, 8 at most
        beq @wd
        ldx nw
        cpx #8
        bcs @w
        lda ag_w
        sta w_at,x
        lda ag_we
        sta w_end,x
        jsr w_drv               ; N: before it: the drive
        beq @w                  ; (N: alone: no word)
        inc nw
        bne @w
@wd:    lda nw
        bne :+
        rts                     ; (Z set)
:       ldy #t_verbs-t_kw       ; the verb
        lda #0
        sta vn
@v:     lda t_kw,y
        beq dl_unk
        ldx #0
        jsr w_is
        beq @go
        inc vn
        bne @v
@go:    jsr dl_call
done:   jsr close_all
        lda #1                  ; (Z clear)
        rts
dl_call: lda vn
        asl a
        tax
        lda v_tab+1,x
        pha
        lda v_tab,x
        pha
        rts
dl_unk: ldx #t_verbsq-t_msg     ; ?VERBS: INFO CHECK ...
        jsr msg
        ldy #t_verbs-t_kw
@p:     lda t_kw,y
        beq @pe
:       jsr out
        iny
        lda t_kw,y
        bne :-
        lda #' '
        jsr out
        iny
        bne @p
@pe:    jsr crlf
        jmp done

; abort: back from do_line, the channels closed
abort:  ldx cmd_sp
        txs
        jmp done

stopped:
        jsr CLRCHN
        lda #$0D
        jsr out
        ldx #t_stop-t_msg
        jsr msg
        jmp abort

close_all:
        jsr CLRCHN
        lda #0
        sta QTSW
        lda #LF_DAT
        jsr CLOSE
        lda #LF_DAT2
        jsr CLOSE
        lda #LF_CMD2
        jsr CLOSE
        lda #LF_CMD
        jmp CLOSE

; ---------------------------------------------------------------------------
; Words

; w_drv: word X: N: at its start (8-30) is the drive (udrv), the word starting after it; Z set when nothing is left. Y kept
w_drv:  sty wd_y
        lda #0
        sta num
        lda w_at,x
        tay
@d:     tya
        cmp w_end,x
        bcs @no
        lda BUF,y
        sec
        sbc #'0'
        cmp #10
        bcs @c
        sta tmp
        lda num
        asl a
        asl a
        adc num
        asl a
        adc tmp
        sta num
        iny
        bne @d
@c:     tya
        cmp w_at,x
        beq @no                 ; no digits
        lda BUF,y
        cmp #':'
        bne @no
        lda num
        cmp #8
        bcc @no
        cmp #31
        bcs @no
        sta udrv
        iny                     ; (a word "9:NAME": past "9:")
        tya
        sta w_at,x
        lda BUF,y               ; 9:"A NAME": to its closing quote
        cmp #'"'
        bne @k
        iny
        tya
        sta w_at,x
:       lda BUF,y
        beq :+
        cmp #'"'
        beq :+
        iny
        bne :-
:       tya
        sta w_end,x
        lda BUF,y
        beq @k
        iny                     ; (the line goes on after the quote)
        sty wd_y
@k:     ldy wd_y
        lda w_at,x
        cmp w_end,x             ; Z set: nothing left
        rts
@no:    ldy wd_y
        lda #1                  ; (Z clear)
        rts

; w_is: word X against the text at t_kw + Y: Z set when the same; Y past
; the text's 0; X kept
w_is:   stx wi_x
        lda w_end,x
        sta wi_e
        lda w_at,x
        tax
        lda #0
        sta wi_d
@l:     lda t_kw,y
        beq @end
        cpx wi_e
        bcs @df
        cmp BUF,x
        beq @n
@df:    lda #1
        sta wi_d
@n:     inx
        iny
        bne @l
@end:   iny
        cpx wi_e
        beq :+
        lda #1
        sta wi_d
:       ldx wi_x
        lda wi_d
        rts

; w_num: word X as a number, decimal or $hex, 0-255 in A; carry set when
; it is not one. X kept
w_num:  stx wn_x
        lda #10
        sta nbase
        lda #0
        sta num
        lda w_at,x
        tay
        lda BUF,y
        cmp #'$'
        bne :+
        lda #16
        sta nbase
        iny
:       tya
        cmp w_end,x
        bcs @bad
@d:     lda BUF,y
        sec
        sbc #'0'
        cmp #10
        bcc :+
        sbc #'A'-'0'-10
        cmp #10
        bcc @bad
:       cmp nbase
        bcs @bad
        sta wn_d                ; num = num * base + the digit
        lda num
        sta wn_v
        lda #0
        sta num
        ldx nbase
:       lda num
        clc
        adc wn_v
        bcs @bad
        sta num
        dex
        bne :-
        lda num
        clc
        adc wn_d
        bcs @bad
        sta num
        iny
        ldx wn_x
        tya
        cmp w_end,x
        bcc @d
        lda num
        clc
        rts
@bad:   ldx wn_x
        sec
        rts

; w_text: word X's text printed
w_text: lda w_at,x
        tay
:       tya
        cmp w_end,x
        bcs :+
        lda BUF,y
        jsr out
        iny
        bne :-
:       rts

; cb_word: word X's text appended to the command (cbuf)
cb_word:
        stx cw_x
        lda w_at,x
        tay
:       ldx cw_x
        tya
        cmp w_end,x
        bcs :+
        lda BUF,y
        jsr cbc
        iny
        bne :-
:       rts

; nwords: carry set (and ?ARGUMENTS shown, abort) when there are fewer
; than A words
nwords: cmp nw
        beq :+
        bcc :+
        ldx #t_args-t_msg
        jsr msg
        jmp abort
:       rts

        .include "dupcore.inc"  ; the disk: blocks, kind, BAM, directory

; ---------------------------------------------------------------------------
; Asking

; confirm: " DRIVE 9, "NAME" ID? (Y/N)" (the name with dn_ok, from HDR);
; Y goes on, any other key: CANCELLED and abort. With /F: the line
; without the question, not asked
ask:    jsr undo_note
        ldx #0                  ; the verb as typed
        jsr w_text
confirm:
        ldx #t_drive-t_msg
        jsr msg
        lda c_drv
        jsr pr8
        lda dn_ok
        beq :+
        lda #','
        jsr out
        lda #' '
        jsr out
        jsr pr_cn
:       arg_test 'F'
        beq :+
        jsr crlf
        jmp undo_keep
:       ldx #t_yn-t_msg         ; ? (Y/N)
        jsr msg
        lda #0
        sta NDX
:       jsr GETIN
        beq :-
        cmp #'Y'
        bne :+
        jsr out
        jsr crlf
        jmp undo_keep           ; (the copy, before the first write)
:       lda #'N'
        jsr out
        jsr crlf
        ldx #t_cancel-t_msg
        jsr msg
        jmp abort

; ---------------------------------------------------------------------------
; The verbs

; INFO: DRIVE 8: 1541 DISK, DOS 2A / "NAME" ID / 664 BLOCKS FREE /
; 18 DIRECTORY BLOCKS, 3 ENTRIES FREE
v_info: jsr prep_dir
        ldx #t_drv-t_msg2
        jsr msg2
        lda udrv
        jsr pr8
        ldx #t_15-t_msg2        ; ": 15"
        jsr msg2
        ldx kind
        lda t_kinds-1,x
        jsr out
        lda #'1'
        jsr out
        ldx #t_disk-t_msg2      ; " DISK, DOS "
        jsr msg2
        lda noff
        clc
        adc #$15
        tax
        lda HDR,x
        jsr out
        lda HDR+1,x
        jsr out
        jsr crlf
        jsr pr_dname
        jsr crlf
        jsr free_n
        jsr pr24
        ldx #t_free-t_msg2
        jsr msg2
        lda nblk
        jsr pr8
        ldx #t_dblk-dc_txt
        jsr dc_pr
        jsr n_empty
        jsr pr24
        ldx #t_efree-dc_txt
        jmp dc_pr

; CHECK: the chain, the BAM, two entries on the same block (dupcore)
v_check:
        jsr prep_dir
        jmp dc_check

bl_bad: ldx #t_bad-t_msg2
        jsr msg2
        jmp abort

; BLOCK T S: the block, 8 bytes a line: .:00 12 01 41 00 ... ..A.
v_block:
        lda #3
        jsr nwords
        ldx #1
        jsr w_num
        bcs bl_bad
        sta bt
        ldx #2
        jsr w_num
        bcs bl_bad
        sta bs
        lda udrv
        sta s_drv
        ldx #0
        jsr open_dr
        lda #>BLK
        jsr bp_set
        jsr rd_blk
        jsr chk
        lda #0
        sta bj
@l:     lda #'.'
        jsr out
        lda #':'
        jsr out
        lda bj
        jsr hex2
        ldx bj
        ldy #8
:       lda #' '
        jsr out
        lda BLK,x
        jsr hex2
        inx
        dey
        bne :-
        lda #' '
        jsr out
        ldx bj
        ldy #8
:       lda BLK,x               ; a control code as "."
        pha
        and #$7F
        cmp #$20
        pla
        bcs :+
        lda #'.'
:       jsr out
        lda #0
        sta QTSW
        inx
        dey
        bne :--
        jsr crlf
        jsr more
        bne :+
        jmp abort
:       lda bj
        clc
        adc #8
        sta bj
        bne @l
        rts

; LABEL "NAME,ID": the header's name and ID
v_label:
        lda #2
        jsr nwords
        jsr prep
        ldx #1
        lda w_at,x
        tay
        ldx noff
        lda #16
        sta tmp
@n:     tya                     ; the name, to "," (16 at most), $A0 after
        ldy #1
        cmp w_end,y
        tay
        bcs @pad
        lda BUF,y
        cmp #','
        beq @pad
        sta HDR,x
        iny
        inx
        dec tmp
        bne @n
@pad:   lda tmp
        beq @id
        lda #$A0
:       sta HDR,x
        inx
        dec tmp
        bne :-
@id:    lda BUF,y               ; ",ID": the two characters after it
        cmp #','
        bne @w
        iny
        lda noff
        clc
        adc #$12
        tax
        lda #2
        sta tmp
:       tya
        ldy #1
        cmp w_end,y
        tay
        bcs @w
        lda BUF,y
        sta HDR,x
        iny
        inx
        dec tmp
        bne :-
@w:     jsr ask
        lda dtrk
        sta bt
        lda #0
        sta bs
        lda #>HDR
        jsr bp_set
        jsr wr_blk
        jsr chk
        ldx #c_i0-t_cmds
        jsr sendt
        jsr chk
        jsr pr_dname
        jmp crlf

; each: each used entry matching word 1 (separators not), evec called
; with p1 at it; none: ?NO FILE and abort
each:   lda #0
        sta nmatch
        jsr p1_first
@e:     beq @end
        ldy #R_FL
        lda (p1),y
        cmp #F_USED             ; used, not a separator
        bne :+
        ldx #1
        jsr match
        bcc :+
        inc nmatch
        jsr @call
:       jsr p1_next
        jmp @e
@end:   lda nmatch
        bne :+
        ldx #t_nofile-t_msg
        jsr msg
        jmp abort
:       rts
@call:  jmp (evec)

; TYPE PAT PRG|SEQ|USR: the type in the type byte's low bits (not REL,
; not DEL)
v_type: lda #3
        jsr nwords
        ldx #2
        ldy #k_seq-t_kw
        jsr w_is
        ldy #1
        tax
        beq @t
        ldx #2
        ldy #k_prg-t_kw
        jsr w_is
        ldy #2
        tax
        beq @t
        ldx #2
        ldy #k_usr-t_kw
        jsr w_is
        ldy #3
        tax
        beq @t
        ldx #t_bad-t_msg2
        jsr msg2
        jmp abort
@t:     sty newt
        lda #<ty_one
        ldx #>ty_one
ed_each:
        sta evec
        stx evec+1
        jsr prep_dir
        jsr each
        jmp dir_save
ty_one: ldy #R_TYP
        lda (p1),y
        and #7
        beq @no                 ; DEL
        cmp #4
        bcs @no                 ; REL (or more)
        lda (p1),y
        and #$F8
        ora newt
        sta (p1),y
        jmp mark_dirty
@no:    ldx #t_notype-t_msg2    ; ?NOT REL OR DEL: "NAME"
        jsr msg2
        jsr pr_name
        jmp crlf

; LOCK PAT, UNLOCK PAT: the type byte's bit 6
v_lock: lda #$40
        bne :+
v_unlock:
        lda #0
:       sta newt
        lda #2
        jsr nwords
        lda #<lk_one
        ldx #>lk_one
        jmp ed_each
lk_one: ldy #R_TYP
        lda (p1),y
        and #$BF
        ora newt
        sta (p1),y
        jmp mark_dirty

; SORT [/N /T /S /A]: in each group (the files before the first
; separator, each folder's) sorted by the key; /A: the folders too
v_sort: lda #0
        sta key
        arg_test 'T'
        beq :+
        lda #1
        sta key
:       arg_test 'S'
        beq :+
        lda #2
        sta key
:       jsr prep_dir
        jsr ord_used
        lda #<ORD               ; each group's files sorted
        sta wk
        sta ga
        lda #>ORD
        sta wk+1
        sta ga+1
@w:     lda wk
        sta op
        lda wk+1
        sta op+1
        jsr op_used
        beq @last
        jsr op_p1
        ldy #R_FL
        lda (p1),y
        bpl @nx
        lda wk                  ; a separator: the group before it
        sta gb
        lda wk+1
        sta gb+1
        jsr isort
        lda wk
        clc
        adc #2
        sta ga
        lda wk+1
        adc #0
        sta ga+1
@nx:    lda wk
        clc
        adc #2
        sta wk
        bcc @w
        inc wk+1
        bne @w
@last:  lda wk
        sta gb
        lda wk+1
        sta gb+1
        jsr isort
        arg_test 'A'
        beq :+
        jsr gsort
:       jmp dir_save

; MOVE PAT TO FOLDER, MOVE PAT BEFORE NAME, MOVE PAT AFTER NAME
v_move: lda #4
        jsr nwords
        jsr prep_dir
        jsr ord_used
        lda #<mk_one
        sta evec
        lda #>mk_one
        sta evec+1
        jsr each
        ldx #2                  ; where to
        ldy #k_to-t_kw
        jsr w_is
        beq @to
        ldx #2
        ldy #k_before-t_kw
        jsr w_is
        beq @bef
        ldx #2
        ldy #k_after-t_kw
        jsr w_is
        beq @aft
        ldx #t_bad-t_msg2
        jsr msg2
        jmp abort
@to:    jsr find_fold           ; the end of the folder: its next
        jmp mv_build            ;  separator
@bef:   jsr find3
        jmp mv_build
@aft:   jsr find3
        jsr op_next
        jmp mv_build
mk_one: ldy #R_FL
        lda (p1),y
        ora #F_MARK
        sta (p1),y
        rts

; find3: op at the first used, not marked entry matching word 3; none:
; ?NO FILE and abort
find3:  lda #<ORD
        sta op
        lda #>ORD
        sta op+1
@l:     jsr op_used
        beq @no
        jsr op_p1
        ldy #R_FL
        lda (p1),y
        and #F_MARK
        bne :+
        ldx #3
        jsr match
        bcs @r
:       jsr op_next
        jmp @l
@no:    ldx #t_nofile-t_msg
        jsr msg
        jmp abort
@r:     rts

; find_fold: op after folder word 3's last entry (at the next separator
; or o_used); none: ?NO FOLDER and abort
find_fold:
        lda #<ORD
        sta op
        lda #>ORD
        sta op+1
@l:     jsr op_used
        beq @no
        jsr op_p1
        ldy #R_FL
        lda (p1),y
        bpl @nx
        ldx #3
        jsr match
        bcs @in
@nx:    jsr op_next
        jmp @l
@in:    jsr op_next             ; to the next separator
        jsr op_used
        beq @r
        jsr op_p1
        ldy #R_FL
        lda (p1),y
        bpl @in
@r:     rts
@no:    ldx #t_nofold-t_msg2
        jsr msg2
        jmp abort

; FOLDER NAME [AFTER NAME]: a new separator, ----NAME---- (DEL, no
; blocks), in the first empty entry; after the used ones, or AFTER
v_folder:
        lda #2
        jsr nwords
        ldx #1
        lda w_end,x
        sec
        sbc w_at,x
        sta tmp                 ; the name's length: 8 at most, 4 dashes
        ldy #4                  ;  each side; 12, 2
        cmp #9
        bcc :+
        ldy #2
        cmp #13
        bcc :+
        ldx #t_long-t_msg2
        jsr msg2
        jmp abort
:       sty dash
        jsr prep_dir
        jsr ord_used
        lda o_used
        cmp o_end
        bne :+
        lda o_used+1
        cmp o_end+1
        bne :+
        ldx #t_full-t_msg2      ; ?DIRECTORY FULL
        jsr msg2
        jmp abort
:       lda o_used
        sta op
        lda o_used+1
        sta op+1
        jsr op_p1               ; the new entry
        jsr mark_dirty
        ldy #R_TYP
        lda #$80                ; DEL, closed
        sta (p1),y
        lda #0
        iny
        sta (p1),y
        iny
        sta (p1),y
        ldy #R_NAME+16          ; nothing after the name
:       sta (p1),y
        iny
        cpy #32
        bcc :-
        ldy #R_NAME
        jsr @dash
        ldx #1
        lda w_at,x
        sta m_i
@c:     ldx #1
        lda m_i
        cmp w_end,x
        bcs @cd
        tax
        lda BUF,x
        sta (p1),y
        iny
        inc m_i
        bne @c
@cd:    jsr @dash
        lda #$A0
:       cpy #R_NAME+16
        bcs :+
        sta (p1),y
        iny
        bne :-
:       ldy #R_FL
        lda #F_USED|F_SEP
        sta (p1),y
        jsr op_next             ; in the used ones
        lda op
        sta o_used
        lda op+1
        sta o_used+1
        lda nw
        cmp #4
        bcc @end
        ldx #2
        ldy #k_after-t_kw
        jsr w_is
        beq :+
        ldx #t_bad-t_msg2
        jsr msg2
        jmp abort
:       ldy #R_FL               ; moved: after word 3
        lda #F_USED|F_SEP|F_MARK
        sta (p1),y
        jsr find3
        jsr op_next
        jmp mv_build
@end:   jmp dir_save
@dash:  ldx dash
        lda #'-'
:       sta (p1),y
        iny
        dex
        bne :-
        rts

; NEW "NAME,ID": the disk formatted (asked)
v_new:  lda #2
        jsr nwords
        jsr prep_ask
        jsr undo_note
        ldx #t_format-t_msg
        jsr msg
        jsr confirm
        jsr cb0
        ldx #c_n0-t_cmds
        jsr cbt
        ldx #1
        jsr cb_word
        jmp send_pr

; prep_ask: the drive (side 0) opened, its disk's name read (dname)
prep_ask:
        lda udrv
        sta s_drv
        ldx #0
        jsr open_dr
        jmp dname

; send_pr: the command sent, the drive's answer shown
send_pr:
        jsr send
        jmp pr_st

; VALIDATE: the drive's V0 (asked: it scratches what it does not know)
v_valid:
        jsr prep_ask
        jsr undo_note
        ldx #t_valid-t_msg
        jsr msg
        jsr confirm
        ldx #c_v0-t_cmds
        jsr sendt
        jmp pr_st

; UNDO [N]: the undo copy (dupcore: DU.UNDO in the REU) written back,
; asked; a disk of another kind or ID refused (/F: the ID not looked at).
; The disk as it was is kept first, so UNDO again puts it back
v_undo: lda nw                  ; UNDO 9 (as UNDO 9:)
        cmp #2
        bcc @get
        ldx #1
        jsr w_num
        bcs @bad
        cmp #8
        bcc @bad
        cmp #31
        bcc :+
@bad:   jmp bl_bad
:       sta udrv
@get:   jsr undo_get
        bcc :+
        ldx #t_noundo-t_msg     ; ?NO UNDO COPY
        jsr msg
        jsr rx_ok
        bne @nr
        jmp crlf
@nr:    ldx #t_nore-dc_txt+12   ; (NO REU)
        jsr dc_pr
        jmp abort
:       ldx #t_ucopy-t_msg      ; THE COPY: DRIVE 8, "NAME" ID
        jsr msg
        lda RB+U_DRV
        jsr pr8
        lda #','
        jsr out
        lda #' '
        jsr out
        ldx #17                 ; (pr_cn prints cn)
:       lda RB+U_CN,x
        sta cn,x
        dex
        bpl :-
        jsr pr_cn
        jsr crlf
        jsr prep                ; the disk now
        lda kind
        cmp RB+U_KIND
        bne @oth
        arg_test 'F'
        bne @go
        lda cn+16
        cmp RB+U_CN+16
        bne @oth
        lda cn+17
        cmp RB+U_CN+17
        beq @go
@oth:   ldx #t_other-t_msg      ; ?ANOTHER DISK
        jsr msg
        jmp abort
@go:    jsr ask
        jmp undo_put

; INIT: I0
v_init: lda udrv
        sta s_drv
        ldx #0
        jsr sel
        lda c_drv
        ldy c_cmd
        jsr copen
        ldx #c_i0-t_cmds
        jsr sendt
        jmp pr_st

; SCRATCH PAT: S0:PAT (asked)
v_scratch:
        lda #2
        jsr nwords
        jsr prep_ask
        jsr undo_note
        ldx #t_scr-t_msg        ; SCRATCH "PAT" ON
        jsr msg
        lda #'"'
        jsr out
        ldx #1
        jsr w_text
        lda #'"'
        jsr out
        jsr confirm
        jsr cb0
        ldx #c_s0-t_cmds
        jsr cbt
        ldx #1
        jsr cb_word
        jmp send_pr

; RENAME OLD [TO] NEW: R0:NEW=OLD
v_rename:
        lda #3
        jsr nwords
        lda #2
        sta vn
        ldx #2
        ldy #k_to-t_kw
        jsr w_is
        bne :+
        lda #4
        jsr nwords
        lda #3
        sta vn
:       jsr prep_ask
        jsr ask
        jsr cb0
        ldx #c_r0-t_cmds
        jsr cbt
        ldx vn
        jsr cb_word
        lda #'='
        jsr cbc
        ldx #1
        jsr cb_word
        jmp send_pr

; DRIVE: UI, the drive's DOS in its answer (73, ...); the drive is reset
v_drive:
        lda udrv
        sta s_drv
        ldx #0
        jsr sel
        lda c_drv
        ldy c_cmd
        jsr copen
        ldx #c_ui-t_cmds
        jsr sendt
        jmp pr_st

; @[COMMAND]: the drive's answer, or the command sent and its answer;
; one that writes (N S R C V B: format, scratch, rename, copy, validate,
; blocks) asked first
v_raw:  ldy raw                 ; @9:CMD: drive 9
        sty w_at
:       lda BUF,y
        beq :+
        iny
        bne :-
:       sty w_end
        ldx #0
        jsr w_drv
        lda w_at
        sta raw
        lda udrv
        sta s_drv
        ldx #0
        jsr sel
        lda c_drv
        ldy c_cmd
        jsr copen
        ldy raw
        lda BUF,y
        bne :+
        ldx c_cmd               ; the answer alone
        jsr st_get
        jmp pr_st
:       ldx #5                  ; one that writes: asked
:       cmp t_wcmd,x
        beq @ask
        dex
        bpl :-
        bmi @go
@ask:   jsr open_dat
        jsr dname
        jsr undo_note
        lda #'@'
        jsr out
        ldy raw
:       lda BUF,y
        jsr out
        iny
        lda BUF,y
        bne :-
        jsr confirm
@go:    jsr cb0
        ldy raw
:       lda BUF,y
        beq :+
        jsr cbc
        iny
        bne :-
:       jmp send_pr

; ---------------------------------------------------------------------------
; Output

; msg2: the text at t_msg2 + X
msg2:   lda t_msg2,x
        beq :+
        jsr out
        inx
        bne msg2
:       rts

        .include "dosch.inc"    ; f_open, st_get, st_chk, pr_st, copen
        .include "textout.inc"  ; out, msg, hex2, pr24
        .include "more.inc"     ; SPACE pauses
        .include "fakedir.inc"  ; fd_sep: a separator, its label

        .segment "RODATA"
v_tab:  .word v_info-1, v_check-1, v_block-1, v_sort-1, v_move-1
        .word v_folder-1, v_type-1, v_lock-1, v_unlock-1, v_label-1
        .word v_new-1, v_valid-1, v_init-1, v_scratch-1, v_rename-1
        .word v_drive-1, v_undo-1
t_kw:
k_to:     .byte "TO", 0
k_before: .byte "BEFORE", 0
k_after:  .byte "AFTER", 0
k_prg:    .byte "PRG", 0
k_seq:    .byte "SEQ", 0
k_usr:    .byte "USR", 0
t_verbs:  .byte "INFO", 0, "CHECK", 0, "BLOCK", 0, "SORT", 0, "MOVE", 0
          .byte "FOLDER", 0, "TYPE", 0, "LOCK", 0, "UNLOCK", 0, "LABEL", 0
          .byte "NEW", 0, "VALIDATE", 0, "INIT", 0, "SCRATCH", 0
          .byte "RENAME", 0, "DRIVE", 0, "UNDO", 0, 0
        .assert * - t_kw <= 256, error, "t_kw: in 256 bytes"
t_cmds:
c_bp:   .byte "B-P", 0
c_d0:   .byte " 0", 0
c_i0:   .byte "I0", 0
c_v0:   .byte "V0", 0
c_n0:   .byte "N0:", 0
c_s0:   .byte "S0:", 0
c_r0:   .byte "R0:", 0
c_ui:   .byte "UI", 0
t_msg:
t_title:  .byte "DUP V", DUP_VERSION, $0D, 0
t_prompt: .byte "DUP>", 0
t_nodrv:  .byte "?NO DRIVE", $0D, 0
t_stop:   .byte "STOPPED", $0D, 0
t_nofile: .byte "?NO FILE", $0D, 0
t_args:   .byte "?ARGUMENTS", $0D, 0
t_verbsq: .byte "?VERBS: ", 0
t_drive:  .byte " DRIVE ", 0
t_yn:     .byte "? (Y/N) ", 0
t_wcmd:   .byte "NSRCVB"            ; @: the commands that write, asked
t_cancel: .byte "CANCELLED", $0D, 0
t_format: .byte "FORMAT", 0
t_valid:  .byte "VALIDATE", 0
t_scr:    .byte "SCRATCH ", 0
t_noundo: .byte "?NO UNDO COPY", 0
t_ucopy:  .byte "THE COPY: DRIVE ", 0
t_other:  .byte "?ANOTHER DISK", $0D, 0
        .assert * - t_msg <= 256, error, "msg: the texts in 256 bytes"
t_msg2:
t_drv:    .byte "DRIVE ", 0
t_15:     .byte ": 15", 0
t_disk:   .byte " DISK, DOS ", 0
t_free:   .byte " BLOCKS FREE", $0D, 0
t_bad:    .byte "?BAD ARGUMENT", $0D, 0
t_notype: .byte "?NOT REL OR DEL: ", 0
t_nofold: .byte "?NO FOLDER", $0D, 0
t_long:   .byte "?NAME TOO LONG", $0D, 0
t_full:   .byte "?DIRECTORY FULL", $0D, 0
        .assert * - t_msg2 <= 256, error, "msg2: the texts in 256 bytes"
t_kinds:  .byte "478"

        .segment "BSS"
sp_save: .res 1
cmd_sp:  .res 1
drive:   .res 1                 ; DUP's drive (it came from)
udrv:    .res 1                 ; the drive of this line
raw:     .res 1
nw:      .res 1
w_at:    .res 8
w_end:   .res 8
vn:      .res 1
wi_x:    .res 1
wi_e:    .res 1
wi_d:    .res 1
num:     .res 1
nbase:   .res 1
tmp:     .res 1
tmp2:    .res 1
tmp3:    .res 1
tmp4:    .res 1
obuf:    .res 2                 ; a name opened ("#")
obl:     .res 1
sbuf:    .res 40                ; the drive's answer
slen:    .res 1
nmatch:  .res 1
evec:    .res 2
newt:    .res 1
wk:      .res 2
wn_x:    .res 1
wd_y:    .res 1
cw_x:    .res 1
wn_d:    .res 1
wn_v:    .res 1
dash:    .res 1
col:     .res 1
n24:     .res 3
fd_a:    .res 1                 ; (fakedir.inc)
fd_b:    .res 1
fd_c:    .res 1
