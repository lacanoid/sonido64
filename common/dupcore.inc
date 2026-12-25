; ===========================================================================
; dupcore.inc - DUP's engine (docs/DUP.md, How it works; docs/DISKUTIL.md,
; How it is built): a CBM disk's blocks, kind, BAM and directory, for DUP
; and DISK UTILITY. Block access by U1, U2 and B-P through a "#" channel;
; the error channel after every command.
;
;   open_dr, open_dat, sel   a drive's channels (side X: s_drv)
;   send, sendt, rd, rd_blk, wr_blk, bp_set    commands, blocks
;   detect, prep, prep_dir   the disk's kind (1541, 1571, 1581), header
;                            (HDR), BAM; its directory too (ENT, ORD)
;   spt, bam_at, is_free, free_n     tracks, the BAM, blocks free
;   dir_load, dir_save       the directory read; written back in ORD's
;                            order, the changed blocks only, verified
;   ord_id, ord_used, isort, gsort, mv_build, mark_dirty  the order
;   ord_sort, mv_ord, sep_make  every group sorted; moved in memory
;                            only; a new separator (a fake folder)
;   match, nch, pr_name, pr_dname, dname, cn_get, pr_cn   names
;   n_empty, dc_check        CHECK's tests
;
; The program gives: the buffers HDR, BAM (2 pages), BLK, BLK2, ORD, ORD2,
; ENT (37 pages); LF_DAT, LF_DAT2, LF_CMD, LF_CMD2; zero page bp, p1, p2,
; np, op, oq; udrv, w_at, w_end, BUF (match's
; words); tmp, tmp3, tmp4, n24, sbuf, slen, obuf, obl; abort, stopped,
; ask (before dir_save's first write); out, crlf, pr24 (textout.inc),
; copen, f_open, st_get, pr_st (dosch.inc), fd_sep (fakedir.inc).
;
; DC_HOOK (DISK UTILITY): dc_hook called before each block (bt, bs; A, X, Y
; free), uk_fail (not returning) when the REU has no room for the undo
; copy, uk_mark before UB is used, uk_off (not 0: no undo copies),
; dc_check counts on from the program's nbad.
; ===========================================================================

R_FL   = 0                      ; an entry in ENT: our flags (the link's
R_LL   = 1                      ;  bytes, kept in lnk_t, lnk_s): F_USED,
R_TYP  = 2                      ;  F_SEP, F_MARK; its label's length;
R_TS   = 3                      ;  the DOS's 30 bytes: the type, the first
R_NAME = 5                      ;  block, the name (16, $A0 after it),
R_SIZE = 30                     ;  the blocks
F_SEP  = $80
F_USED = $40
F_MARK = $20

; ---------------------------------------------------------------------------
; The drive: channels, commands, blocks

; open_dr: side X (0 the drive, 1 the destination: s_drv), its command
; channel and a data channel "#"; ?NO DRIVE, the drive's error: abort
open_dr:
        jsr sel
        lda c_drv
        ldy c_cmd
        jsr copen
open_dat:
        lda #0                  ; (the data channel open: undo_keep)
        sta dc_dch
        lda #'#'
        sta obuf
        lda #1
        sta obl
        lda c_dat
        ldx c_drv
        ldy c_cmd
        jsr f_open
chk:    bcc :+
        jsr pr_st
        jmp abort
:       rts

; sel: side X chosen: c_cmd, c_dat, c_drv
sel:    lda s_cmd,x
        sta c_cmd
        lda s_dat,x
        sta c_dat
        lda s_drv,x
        sta c_drv
        rts

; cb0, cbc: the command emptied, A appended (X used); cbd: A in decimal
cb0:    lda #0
        sta cbl
        rts
cbc:    ldx cbl
        sta cbuf,x
        inc cbl
        rts
cbd:    ldy #0
        sty cbh
:       cmp #100
        bcc :+
        sbc #100
        iny
        bne :-
:       sta tmp4
        tya
        beq :+
        ora #'0'
        jsr cbc
        inc cbh
:       lda tmp4
        ldy #0
:       cmp #10
        bcc :+
        sbc #10
        iny
        bne :-
:       sta tmp4
        tya
        bne :+
        ldx cbh
        beq :++
:       ora #'0'
        jsr cbc
:       lda tmp4
        ora #'0'
        jmp cbc
; cbt: the text at t_cmds + X appended
cbt:    lda t_cmds,x
        beq :+
        stx tmp3
        jsr cbc
        ldx tmp3
        inx
        bne cbt
:       rts

; cb_u: "U1 2 0 T S" (A '1' or '2'; bt, bs); cb_bp: "B-P 2 0"
cb_u:   pha
        jsr cb0
        lda #'U'
        jsr cbc
        pla
        jsr cbc
        jsr cb_ch
        lda #' '
        jsr cbc
        lda bt
        jsr cbd
        lda #' '
        jsr cbc
        lda bs
        jmp cbd
cb_bp:  jsr cb0
        ldx #c_bp-t_cmds
        jsr cbt
cb_ch:  lda #' '                ; " 2 0": the channel, drive 0
        jsr cbc
        lda c_dat
        jsr cbd
        ldx #c_d0-t_cmds
        jmp cbt

; send: the command (cbuf) to the command channel c_cmd, then its answer
; (st_get: carry set on an error)
send:   ldx c_cmd
        jsr CHKOUT
        ldx #0
:       cpx cbl
        bcs :+
        lda cbuf,x
        jsr CHROUT
        inx
        bne :-
:       lda #$0D
        jsr CHROUT
        jsr CLRCHN
        ldx c_cmd
        jmp st_get
; sendt: the text at t_cmds + X sent
sendt:  stx tmp3
        jsr cb0
        ldx tmp3
        jsr cbt
        jmp send

; rd: block A, X (track, sector) into bp; rd_blk: block bt, bs. Carry set
; on an error (the answer in sbuf)
rd:     sta bt
        stx bs
rd_blk:
.ifdef DC_HOOK
        jsr dc_hook             ; (the program shows the block)
.endif
        lda #'1'
        jsr cb_u
        jsr send
        bcs @r
        ldx c_dat
        jsr CHKIN
        lda #0
        sta bi
:       jsr CHRIN
        ldy bi
        sta (bp),y
        inc bi
        bne :-
        jsr CLRCHN
        clc
@r:     rts

; wr_blk: bp written to block bt, bs; carry set on an error
wr_blk:
.ifdef DC_HOOK
        jsr dc_hook
.endif
        jsr cb_bp
        jsr send
        bcs @r
        ldx c_dat
        jsr CHKOUT
        lda #0
        sta bi
:       ldy bi
        lda (bp),y
        jsr CHROUT
        inc bi
        bne :-
        jsr CLRCHN
        lda #'2'
        jsr cb_u
        jmp send
@r:     rts

; bp_set: bp = page A
bp_set: sta bp+1
        lda #0
        sta bp
        rts

; ---------------------------------------------------------------------------
; The disk: its kind, the BAM

; detect: the disk in the chosen drive: its header (HDR) and BAM read,
; kind (1 1541, 2 1571, 3 1581), dtrk, maxtrk, dirmax, noff (the name's
; place in HDR). Carry set when it could not (the answer in sbuf)
detect: lda #>HDR               ; a 1581's header: 40,0 with "D"
        jsr bp_set
        lda #40
        ldx #0
        jsr rd
        bcs @t18
        lda HDR+2
        cmp #'D'
        bne @t18
        lda HDR                 ; (its directory's track: 40,0 is a file's
        cmp #40                 ;  block on a 1571's second side)
        bne @t18
        lda #3
        sta kind
        lda #40
        sta dtrk
        lda #80
        sta maxtrk
        lda #37
        sta dirmax
        lda #$04
        sta noff
        lda #>BAM
        jsr bp_set
        lda #40
        ldx #1
        jsr rd
        bcs @r
        lda #>(BAM+256)
        jsr bp_set
        lda #40
        ldx #2
        jmp rd
@t18:   lda #>HDR               ; a 1541's: 18,0 with "A"
        jsr bp_set
        lda #18
        ldx #0
        jsr rd
        bcs @r
        lda HDR+2
        cmp #'A'
        bne @bad
        lda #1
        sta kind
        lda #18
        sta dtrk
        sta dirmax
        lda #35
        sta maxtrk
        lda #$90
        sta noff
        ldx #0
:       lda HDR,x
        sta BAM,x
        inx
        bne :-
        lda HDR+3               ; a 1571's: both sides
        bpl @ok
        lda #>(BAM+256)
        jsr bp_set
        lda #53
        ldx #0
        jsr rd
        bcs @ok                 ; (a 1541 drive: one side)
        lda #2
        sta kind
        lda #70
        sta maxtrk
@ok:    clc
@r:     rts
@bad:   ldx #0                  ; ?NOT A 1541, 1571 OR 1581 DISK
:       lda t_notcbm,x
        sta sbuf,x
        beq :+
        inx
        bne :-
:       stx slen
        sec
        rts

; prep: the drive (side 0) opened and its disk read; prep_dir: its
; directory too (ENT, ORD in the directory's order)
prep:   lda udrv
        sta s_drv
        ldx #0
        jsr open_dr
        jsr detect
        jsr chk
        lda #1
        jmp cn_get
prep_dir:
        jsr prep
        jsr dir_load
        jmp ord_id

; spt: track A's sectors
spt:    ldx kind
        cpx #3
        bne :+
        lda #40
        rts
:       cmp #36
        bcc :+
        sbc #35
:       cmp #18
        bcs :+
        lda #21
        rts
:       cmp #25
        bcs :+
        lda #19
        rts
:       cmp #31
        bcs :+
        lda #18
        rts
:       lda #17
        rts

; bam_at: block bt, bs in the BAM: np its byte, A its bit (1 free)
bam_at: lda kind
        cmp #3
        beq @81
        lda bt
        cmp #36
        bcs @71
        asl a                   ; 1541: 4 bytes a track from 4: the
        asl a                   ;  count, 3 bytes of bits
        adc #1
        ldx #>BAM
        bne @add
@71:    sbc #36                 ; 1571's side 2: 53,0, 3 bytes a track
        sta tmp4
        asl a
        adc tmp4
        ldx #>(BAM+256)
        bne @add
@81:    lda bt                  ; 1581: 40,1 and 40,2, 6 bytes a track
        ldx #>BAM               ;  from $10
        cmp #41
        bcc :+
        sbc #40
        ldx #>(BAM+256)
:       sec
        sbc #1
        sta tmp4
        asl a
        adc tmp4
        asl a
        adc #$11
@add:   sta np
        stx np+1
        lda bs
        lsr a
        lsr a
        lsr a
        clc
        adc np
        sta np
        lda bs
        and #7
        tax
        lda ag_bits,x
        rts

; is_free: Z clear when block bt, bs is free in the BAM
is_free:
        jsr bam_at
        ldy #0
        and (np),y
        rts

; free_n: the blocks free, as the DOS counts them (not the directory's
; track, nor a 1571's 53), in n24
free_n: lda #0
        sta n24
        sta n24+1
        sta n24+2
        sta bs
        lda #1
        sta bt
@t:     lda bt
        cmp dtrk
        beq @nx
        cmp #53
        bne :+
        ldx kind
        cpx #2
        beq @nx
:       jsr bam_at
        lda kind
        cmp #2
        bne @m
        lda bt
        cmp #36
        bcc @m
        adc #$DD-36-1           ; 1571's side 2: its counts at 18,0 $DD
        tax
        lda BAM,x
        jmp @add
@m:     lda np                  ; the count: the byte before the bits
        bne :+
        dec np+1
:       dec np
        ldy #0
        lda (np),y
@add:   clc
        adc n24
        sta n24
        bcc @nx
        inc n24+1
@nx:    inc bt
        lda maxtrk
        cmp bt
        bcs @t
        rts

; ---------------------------------------------------------------------------
; The directory: read, its order, written back

; dir_load: the directory's chain into ENT, a block a page (nblk; their
; tracks and sectors dts_t, dts_s, the links lnk_t, lnk_s), each entry's
; flags; a chain off its track, too long or looping: ?DIRECTORY CHAIN
dir_load:
        lda HDR
        sta bt
        lda HDR+1
        sta bs
        lda #0
        sta nblk
@b:     lda bt
        beq @end
        cmp dtrk
        bne @bad
        ldx nblk
        cpx dirmax
        bcs @bad
@seen:  dex                     ; read before: a loop
        bmi @new
        lda dts_t,x
        cmp bt
        bne @seen
        lda dts_s,x
        cmp bs
        bne @seen
        beq @bad
@new:   ldx nblk
        lda bt
        sta dts_t,x
        lda bs
        sta dts_s,x
        lda #0
        sta dirty,x
        txa
        clc
        adc #>ENT
        jsr bp_set
        jsr rd_blk
        jsr chk
        ldx nblk
        ldy #0
        lda (bp),y
        sta lnk_t,x
        sta bt
        iny
        lda (bp),y
        sta lnk_s,x
        sta bs
        inc nblk
        jsr STOP
        bne @b
        jmp stopped
@bad:   ldx #t_chain-dc_txt     ; ?DIRECTORY CHAIN AT T S
        jsr dc_pr
        jsr pr_bts
        jmp abort
@end:   lda nblk
        clc
        adc #>ENT
        sta endpg
        jsr p1_first            ; each entry's flags
@e:     beq @r
        ldy #R_TYP
        lda (p1),y
        beq @fl                 ; (0: empty)
        jsr rec_label
        lda #F_USED
        bcc @fl
        ldy #R_LL
        lda lablen
        sta (p1),y
        lda #F_USED|F_SEP
@fl:    ldy #R_FL
        sta (p1),y
        jsr p1_next
        jmp @e
@r:     rts

; pr_bts: " T S" (bt, bs) and a RETURN
pr_bts: lda #' '
        jsr out
        lda bt
        jsr pr8
        lda #' '
        jsr out
        lda bs
        jsr pr8
        jmp crlf

; p1_first, p1_next: p1 over ENT's entries; Z set at the end
p1_first:
        lda #<ENT
        sta p1
        lda #>ENT
        sta p1+1
        bne p1_end
p1_next:
        lda p1
        clc
        adc #32
        sta p1
        bcc p1_end
        inc p1+1
p1_end: lda p1+1
        cmp endpg
        rts

; rec_label: p1's name copied to lab (lablen); carry set when it is a
; separator, its label at lab (lablen; 0 none: a folder's end)
rec_label:
        ldy #R_NAME
        ldx #0
:       lda (p1),y
        cmp #$A0
        beq :+
        sta lab,x
        iny
        inx
        cpx #16
        bcc :-
:       stx lablen
        lda #<lab
        sta np
        lda #>lab
        sta np+1
        txa
        jsr fd_sep
        sta lablen
        rts

; ord_id: ORD the directory's order (o_used = o_end, all of it);
; ord_used: the used entries first, the empty ones after them (o_used)
ord_id: lda #0
        beq ord_mk
ord_used:
        lda #F_USED
ord_mk: sta omode
        lda #<ORD
        sta op
        lda #>ORD
        sta op+1
        lda #F_USED             ; pass 1: (ord_used) the used entries
        sta opass
@p:     jsr p1_first
@e:     beq @pd
        lda omode
        beq @put
        ldy #R_FL
        lda (p1),y
        and #F_USED
        cmp opass
        bne @nx
@put:   ldy #0
        lda p1
        sta (op),y
        iny
        lda p1+1
        sta (op),y
        jsr op_next
@nx:    jsr p1_next
        jmp @e
@pd:    lda opass
        beq @end
        lda op
        sta o_used
        lda op+1
        sta o_used+1
        lda omode               ; ord_id: one pass
        beq @end
        lda #0
        sta opass
        beq @p
@end:   lda op
        sta o_end
        lda op+1
        sta o_end+1
        rts

op_next:
        lda op
        clc
        adc #2
        sta op
        bcc :+
        inc op+1
:       rts

; op_p1: p1 = the entry at op
op_p1:  ldy #0
        lda (op),y
        sta p1
        iny
        lda (op),y
        sta p1+1
        rts

; op_used: Z set when op is at o_used; op_end: at o_end
op_used:
        lda op
        cmp o_used
        bne :+
        lda op+1
        cmp o_used+1
:       rts
op_end: lda op
        cmp o_end
        bne :+
        lda op+1
        cmp o_end+1
:       rts

; mark_dirty: p1's block is to be written
mark_dirty:
        lda p1+1
        sec
        sbc #>ENT
        tax
        lda #1
        sta dirty,x
        rts

; dir_save: ENT's entries in ORD's order written back into the
; directory's blocks: a block whose entries moved or changed is built in
; BLK (its link as it was), written, read back and compared; then I0
dir_save:
        lda #0
        sta nwr
        sta nbad
        sta bk
        lda #<ORD
        sta op
        lda #>ORD
        sta op+1
@b:     lda bk
        cmp nblk
        bcc :+
        jmp @end
:       tax
        lda dirty,x
        sta tmp
        lda #<BLK
        sta p2
        lda #>BLK
        sta p2+1
        lda #0                  ; an entry's place: ENT + bk*256 + j*32
        sta bj
@j:     jsr op_p1
        lda bj
        cmp p1
        bne @ch
        lda bk
        clc
        adc #>ENT
        cmp p1+1
        beq :+
@ch:    inc tmp                 ; not the entry that was there
:       ldy #R_TYP
:       lda (p1),y
        sta (p2),y
        iny
        cpy #32
        bcc :-
        lda #0
        ldy #R_FL
        sta (p2),y
        iny
        sta (p2),y
        jsr op_next
        lda p2
        clc
        adc #32
        sta p2
        lda bj
        clc
        adc #32
        sta bj
        bne @j
        ldx bk                  ; the link as it was
        lda lnk_t,x
        sta BLK
        lda lnk_s,x
        sta BLK+1
        lda tmp
        beq @nx
        lda nwr                 ; the first block to write: asked
        bne :+
        jsr ask
        ldx bk
:       lda dts_t,x
        sta bt
        lda dts_s,x
        sta bs
        lda #>BLK
        jsr bp_set
        jsr wr_blk
        jsr chk
        inc nwr
        lda #>BLK2              ; read again, compared
        jsr bp_set
        jsr rd_blk
        jsr chk
        ldx #0
:       lda BLK,x
        cmp BLK2,x
        bne @vf
        inx
        bne :-
        beq @nx
@vf:    inc nbad
        ldx #t_verify-dc_txt   ; ?VERIFY FAILED T S
        jsr dc_pr
        jsr pr_bts
@nx:    inc bk
        jmp @b
@end:   lda nwr
        bne :+
        ldx #t_nochg-dc_txt    ; NO CHANGE
        jmp dc_pr
:
ds_i0:  ldx #c_i0-t_cmds        ; the drive forgets the old directory
        jsr sendt
        jsr chk
        lda nwr
        jsr pr8
        ldx #t_written-dc_txt  ; 3 BLOCKS WRITTEN
        jmp dc_pr

; ---------------------------------------------------------------------------
; Names

; match: carry set when p1's name matches word X (* the rest, ? one
; character; a separator: its label too)
match:  stx m_x
        lda w_at,x
        sta m_i
        ldx #0                  ; X: in the name
@l:     ldy m_i
        tya
        ldy m_x
        cmp w_end,y
        beq @pend
        tay
        lda BUF,y
        cmp #'*'
        beq @yes
        jsr nch
        beq @lab
        sta tmp
        ldy m_i
        lda BUF,y
        cmp #'?'
        beq @nx
        cmp tmp
        bne @lab
@nx:    inc m_i
        inx
        bne @l
@pend:  jsr nch
        bne @lab
@yes:   ldx m_x
        sec
        rts
@lab:   ldy #R_FL               ; a separator: its label, the same
        lda (p1),y
        bpl @no
        jsr rec_label
        ldx m_x
        lda w_end,x
        sec
        sbc w_at,x
        cmp lablen
        bne @no
        tax
        beq @no2
        ldy m_x
        lda w_at,y
        tay
        ldx #0
:       lda BUF,y
        cmp lab,x
        bne @no
        iny
        inx
        cpx lablen
        bcc :-
        ldx m_x
        sec
        rts
@no:    ldx m_x
@no2:   clc
        rts
; nch: the name's character X (Z set: past its end)
nch:    cpx #16
        bcs :+
        txa
        clc
        adc #R_NAME
        tay
        lda (p1),y
        cmp #$A0
        rts
:       lda #0
        rts

; pr_name: p1's name, in quotes
pr_name:
        lda #'"'
        jsr out
        ldx #0
:       jsr nch
        beq :+
        jsr out
        inx
        bne :-
:       lda #'"'
        jmp out

; pr_dname: the disk's name and ID from HDR: "NAME" ID
pr_dname:
        lda #'"'
        jsr out
        ldx noff
        ldy #16
:       lda HDR,x
        cmp #$A0
        beq :+
        jsr out
        inx
        dey
        bne :-
:       lda #'"'
        jsr out
        lda #' '
        jsr out
        lda noff
        clc
        adc #$12
        tax
        lda HDR,x
        jsr out
        lda HDR+1,x
        jmp out

; ---------------------------------------------------------------------------
; Asking

; dname: the disk in the chosen drive read for its name (dn_ok), then its
; data channel closed (the drive's commands want it free)
dname:  lda #0
        sta dn_ok
        jsr detect
        bcs @c
        lda #1
        jsr cn_get
@c:     lda #1
        sta dc_dch
        lda c_dat
        jmp CLOSE

; cn_get: the name and ID in HDR kept in cn (dn_ok), for the question
cn_get: sta dn_ok               ; (A: 1)
        ldx noff
        ldy #0
:       lda HDR,x
        sta cn,y
        inx
        iny
        cpy #16
        bcc :-
        inx
        inx
        lda HDR,x
        sta cn+16
        lda HDR+1,x
        sta cn+17
        rts

; pr_cn: the name and ID kept: "NAME" ID
pr_cn:  lda #'"'
        jsr out
        ldx #0
:       lda cn,x
        cmp #$A0
        beq :+
        jsr out
        inx
        cpx #16
        bcc :-
:       lda #'"'
        jsr out
        lda #' '
        jsr out
        lda cn+16
        jsr out
        lda cn+17
        jmp out

; ---------------------------------------------------------------------------
; CHECK's tests

; n_empty: the empty entries in n24
n_empty:
        lda #0
        sta n24
        sta n24+1
        sta n24+2
        jsr p1_first
@e:     beq @r
        ldy #R_FL
        lda (p1),y
        bne :+
        inc n24
        bne :+
        inc n24+1
:       jsr p1_next
        jmp @e
@r:     rts

; dc_check: CHECK, after prep_dir: the chain (dir_load), each directory
; block used in the BAM, two entries starting at the same block; the
; findings printed, nbad how many
dc_check:
.ifndef DC_HOOK                 ; (else counted on from the program's)
        lda #0
        sta nbad
.endif
        lda dtrk                ; the header
        sta bt
        lda #0
        sta bs
        jsr ck_bam
        ldx #0
@d:     cpx nblk
        bcs @two
        stx bk
        lda dts_t,x
        sta bt
        lda dts_s,x
        sta bs
        jsr ck_bam
        ldx bk
        inx
        bne @d
@two:   jsr p1_first
@e1:    bne :+
        jmp @sum
:       jsr ck_file
        bcc @n1
        lda p1                  ; p2 over the entries after it
        sta p2
        lda p1+1
        sta p2+1
@e2:    lda p2
        clc
        adc #32
        sta p2
        bcc :+
        inc p2+1
:       lda p2+1
        cmp endpg
        beq @n1
        ldy #R_FL
        lda (p2),y
        and #F_USED
        beq @e2
        ldy #R_TS
        lda (p1),y
        cmp (p2),y
        bne @e2
        iny
        lda (p1),y
        cmp (p2),y
        bne @e2
        inc nbad                ; ?SAME BLOCKS: "A" "B"
        ldx #t_same-dc_txt
        jsr dc_pr
        jsr pr_name
        lda #' '
        jsr out
        lda p1
        pha
        lda p1+1
        pha
        lda p2
        sta p1
        lda p2+1
        sta p1+1
        jsr pr_name
        pla
        sta p1+1
        pla
        sta p1
        jsr crlf
        jsr STOP
        bne @e2
        jmp stopped
@n1:    jsr p1_next
        jmp @e1
@sum:   lda nblk                ; 18 DIRECTORY BLOCKS, 3 ENTRIES FREE
        jsr pr8
        ldx #t_dblk-dc_txt
        jsr dc_pr
        jsr n_empty
        jsr pr24
        ldx #t_efree-dc_txt
        jsr dc_pr
        lda nbad
        bne :+
        ldx #t_ok-dc_txt
        jmp dc_pr
:       jsr pr8
        ldx #t_probs-dc_txt
        jmp dc_pr
; ck_bam: block bt, bs used in the BAM, else ?FREE IN THE BAM: T S
ck_bam: jsr is_free
        beq :+
        inc nbad
        ldx #t_bamfree-dc_txt
        jsr dc_pr
        jmp pr_bts
:       rts
; ck_file: carry set when p1 is a used entry with a first block (track
; not 0)
ck_file:
        ldy #R_FL
        lda (p1),y
        and #F_USED
        beq :+
        ldy #R_TS
        lda (p1),y
        beq :+
        sec
        rts
:       clc
        rts

; ---------------------------------------------------------------------------
; The order: sorted, moved

; isort: ORD from ga to gb sorted (an insertion sort of the pointers)
isort:  lda ga
        clc
        adc #2
        sta op
        lda ga+1
        adc #0
        sta op+1
@i:     lda op                  ; op < gb
        cmp gb
        lda op+1
        sbc gb+1
        bcs @r
        lda op
        sec
        sbc #2
        sta oq
        lda op+1
        sbc #0
        sta oq+1
@j:     ldy #0                  ; (oq) and the one after it
        lda (oq),y
        sta p1
        iny
        lda (oq),y
        sta p1+1
        iny
        lda (oq),y
        sta p2
        iny
        lda (oq),y
        sta p2+1
        jsr cmp_rec
        bcc @ni
        ldy #0                  ; swapped
        lda p2
        sta (oq),y
        iny
        lda p2+1
        sta (oq),y
        iny
        lda p1
        sta (oq),y
        iny
        lda p1+1
        sta (oq),y
        lda oq
        cmp ga
        bne :+
        lda oq+1
        cmp ga+1
        beq @ni
:       lda oq
        sec
        sbc #2
        sta oq
        bcs @j
        dec oq+1
        bcc @j
@ni:    jsr op_next
        jmp @i
@r:     rts

; ord_sort: each group of ORD's used entries (the files before the first
; separator, each folder's) sorted by `key`
ord_sort:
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
        jmp isort

; sep_make: the empty entry p1 (at op) a separator: DEL, closed, no
; blocks, its name the text at np (tmp long) with `dash` dashes each side;
; then one of the used ones (o_used past it; op too)
sep_make:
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
        lda #0
        sta m_i
@c:     lda m_i
        cmp tmp
        bcs @cd
        sty tmp3
        tay
        lda (np),y
        ldy tmp3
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
        rts
@dash:  ldx dash
        beq :++
        lda #'-'
:       sta (p1),y
        iny
        dex
        bne :-
:       rts

; cmp_rec: carry set when p1 comes after p2 (key 0 the name, 1 the type,
; 2 the size; then the name)
cmp_rec:
        lda key
        beq @nm
        cmp #1
        beq @ty
        ldy #R_SIZE+1
        lda (p2),y
        cmp (p1),y
        bne @d
        dey
        lda (p2),y
        cmp (p1),y
        bne @d
        beq @nm
@ty:    ldy #R_TYP
        lda (p1),y
        and #7
        sta tmp4
        lda (p2),y
        and #7
        cmp tmp4
        bne @d
@nm:    ldy #R_NAME
:       lda (p2),y
        cmp (p1),y
        bne @d
        iny
        cpy #R_NAME+16
        bcc :-
        clc
        rts
@d:     bcs :+                  ; p2 above p1: not after
        sec
        rts
:       clc
        rts

; gsort: the groups put in order: the files before the first separator,
; then the folders by their labels, then those without one, as they were
gsort:  lda #0
        sta ng
        lda #<ORD
        sta op
        lda #>ORD
        sta op+1
@f:     jsr op_used             ; each separator: a group starts
        beq @fd
        jsr op_p1
        ldy #R_FL
        lda (p1),y
        bpl @fn
        ldx ng
        cpx #63
        bcs @fn
        lda op
        sta g_lo,x
        lda op+1
        sta g_hi,x
        lda #0
        sta g_done,x
        inc ng
@fn:    jsr op_next
        jmp @f
@fd:    ldx ng                  ; (the end: o_used)
        bne :+
        rts
:
        lda o_used
        sta g_lo,x
        lda o_used+1
        sta g_hi,x
        lda #<ORD2              ; ORD2 made: the files before
        sta oq
        lda #>ORD2
        sta oq+1
        lda #<ORD
        sta op
        lda #>ORD
        sta op+1
        lda g_lo
        sta gb
        lda g_hi
        sta gb+1
        jsr g_copy
@sel:   lda #$FF                ; the smallest label left
        sta gbest
        ldx #0
@g:     cpx ng
        bcs @gd
        lda g_done,x
        bne @gn
        stx gi
        jsr g_label
        ldx gi
        lda lablen
        beq @gn                 ; (no label: after them)
        lda gbest
        bmi @take
        jsr lab_cmp
        ldx gi
        bcs @gn
@take:  stx gbest
        ldy #15
:       lda lab,y
        sta labb,y
        dey
        bpl :-
        lda lablen
        sta labbl
@gn:    inx
        bne @g
@gd:    ldx gbest
        bmi @rest
        jsr g_emit
        jmp @sel
@rest:  ldx #0                  ; those without a label, in order
@q:     cpx ng
        bcs @back
        lda g_done,x
        bne :+
        stx gi
        jsr g_emit
        ldx gi
:       inx
        bne @q
@back:  lda #<ORD2              ; ORD2 back into ORD
        sta op
        lda #>ORD2
        sta op+1
        lda #<ORD
        sta oq
        lda #>ORD
        sta oq+1
        lda o_used
        ldx o_used+1
        jsr gb_o2
        jmp g_copy
@r:     rts

; gb_o2: gb = the place in ORD2 of A, X (a place in ORD)
gb_o2:  sec
        sbc #<ORD
        sta gb
        txa
        sbc #>ORD
        sta gb+1
        lda gb
        clc
        adc #<ORD2
        sta gb
        lda gb+1
        adc #>ORD2
        sta gb+1
        rts

; g_label: group X's separator's label in lab (lablen)
g_label:
        lda g_lo,x
        sta op
        lda g_hi,x
        sta op+1
        jsr op_p1
        jmp rec_label

; g_emit: group X appended to ORD2 (oq), marked done
g_emit: lda #1
        sta g_done,x
        lda g_lo,x
        sta op
        lda g_hi,x
        sta op+1
        lda g_lo+1,x
        sta gb
        lda g_hi+1,x
        sta gb+1
        ; (falls into g_copy)

; g_copy: the entries from op up to gb appended at oq
g_copy: lda op
        cmp gb
        bne :+
        lda op+1
        cmp gb+1
        beq @r
:       ldy #0
        lda (op),y
        sta (oq),y
        iny
        lda (op),y
        sta (oq),y
        jsr op_next
        lda oq
        clc
        adc #2
        sta oq
        bcc g_copy
        inc oq+1
        bne g_copy
@r:     rts

; lab_cmp: carry set when lab (lablen) comes after labb (labbl)
lab_cmp:
        ldy #0
@l:     cpy lablen
        beq @short
        cpy labbl
        beq @long
        lda lab,y
        cmp labb,y
        bne @d
        iny
        bne @l
@short: cpy labbl                ; lab ended first: before; the same:
        beq @long               ;  after (the first stays first)
        clc
        rts
@long:  sec
        rts
@d:     beq @short
        bcs @long
        clc
        rts

; mv_build: the marked entries moved to op (in ORD): ORD2 made, copied
; back; then written
mv_build:
        jsr mv_ord
        jmp dir_save
; mv_ord: the same in memory only (ORD)
mv_ord: lda op
        sta ins
        lda op+1
        sta ins+1
        lda #<ORD2
        sta oq
        lda #>ORD2
        sta oq+1
        lda #<ORD
        sta op
        lda #>ORD
        sta op+1
@l:     lda op                  ; at the place: the marked ones
        cmp ins
        bne :+
        lda op+1
        cmp ins+1
        bne :+
        jsr mv_marked
:       jsr op_end
        beq @back
        jsr op_p1
        ldy #R_FL
        lda (p1),y
        and #F_MARK
        bne :+
        jsr put_p1
:       jsr op_next
        jmp @l
@back:  lda #<ORD2              ; ORD2 back into ORD
        sta op
        lda #>ORD2
        sta op+1
        lda #<ORD
        sta oq
        lda #>ORD
        sta oq+1
        lda o_end
        ldx o_end+1
        jsr gb_o2
        jmp g_copy
; mv_marked: every marked entry appended at oq, in order
mv_marked:
        lda op
        pha
        lda op+1
        pha
        lda #<ORD
        sta op
        lda #>ORD
        sta op+1
@l:     jsr op_end
        beq @r
        jsr op_p1
        ldy #R_FL
        lda (p1),y
        and #F_MARK
        beq :+
        jsr put_p1
:       jsr op_next
        jmp @l
@r:     pla
        sta op+1
        pla
        sta op
        rts
; put_p1: p1 appended at oq
put_p1: ldy #0
        lda p1
        sta (oq),y
        iny
        lda p1+1
        sta (oq),y
        lda oq
        clc
        adc #2
        sta oq
        bcc :+
        inc oq+1
:       rts

; pr8: A in decimal
pr8:    sta n24
        lda #0
        sta n24+1
        sta n24+2
        jmp pr24

; ---------------------------------------------------------------------------
; The undo copy (docs/DUP.md, The undo copy): before a write, the
; directory's whole track (a 1571's 53 too) kept in the REU as xdos64's
; block DU.UNDO (rx_put: it survives a reset); one copy, the last. UB:
; a header page, then the blocks, a page each

UB_PAGES = 41                   ; the header and 40 blocks (a 1581's track)
U_DRV    = 3                    ; the header: "DU", 1; the drive,
U_KIND   = 4                    ;  the disk's kind,
U_TRK    = 5                    ;  the track and its blocks,
U_N      = 6
U_TRK2   = 7                    ;  a second (53: a 1571's BAM), 0 none
U_N2     = 8
U_CN     = 16                   ;  the disk's name and ID (cn, 18)

; rx_ok: Z set when xdos64 and its REU code are there
rx_ok:
.ifdef DC_HOOK
        lda uk_off              ; (the program's: none to be kept)
        bne :+
.endif
        lda XSIG
        cmp #'X'
        bne :+
        lda XSIG+1
        cmp #'U'
        bne :+
        lda rxc_ok
        cmp #1
:       rts

; undo_note: without them, NO UNDO COPY (NO REU), once (uo_said)
undo_note:
        jsr rx_ok
        beq :+
        lda uo_said
        bne :+
        inc uo_said
        ldx #t_nore-dc_txt
        jmp dc_pr
:       rts

; uk_name: rx_name DU.UNDO, rx_start and rx_end the buffer
uk_name:
        ldx #6
:       lda t_uname,x
        sta rx_name,x
        dex
        bpl :-
        lda #7
        sta rx_nlen
        lda #<UB
        sta rx_start
        sta rx_end
        lda #>UB
        sta rx_start+1
        lda #>(UB+UB_PAGES*256)
        sta rx_end+1
        rts

; undo_keep: the disk read (dn_ok), its directory's track(s) into UB and
; kept as DU.UNDO; with no REU, or no disk read, nothing. The data channel
; as it was (dc_dch: closed by dname)
undo_keep:
        lda dn_ok
        beq uk_r
        jsr rx_ok
        beq :+
uk_r:   rts
:
.ifdef DC_HOOK
        jsr uk_mark             ; (UB is used from here on)
.endif
        lda dc_dch
        beq :+
        jsr open_dat
        inc dc_dch
:       ldx #U_CN+17
:       lda cn-U_CN,x           ; the disk's name and ID
        sta UB,x
        dex
        cpx #U_CN
        bcs :-
        lda #'D'
        sta UB
        lda #'U'
        sta UB+1
        lda #1
        sta UB+2
        lda c_drv
        sta UB+U_DRV
        lda kind
        sta UB+U_KIND
        lda #0
        sta UB+U_TRK2
        sta UB+U_N2
        lda kind                ; a 1571: 53 too
        cmp #2
        bne :+
        lda #53
        sta UB+U_TRK2
        jsr spt
        sta UB+U_N2
:       lda dtrk
        sta UB+U_TRK
        jsr spt
        sta UB+U_N
        lda #>UB+1
        sta uk_pg
        ldx #U_TRK
        jsr uk_trk
        ldx #U_TRK2
        jsr uk_trk
        jsr uk_name
        xcall "rx_put"
        bcc :+
.ifdef DC_HOOK
        jmp uk_fail             ; (the program's: nothing written)
.else
        ldx #t_unot-dc_txt      ; ?UNDO COPY NOT KEPT (the REU full)
        jsr dc_pr
.endif
:       lda dc_dch
        beq :+
        dec dc_dch
        lda c_dat
        jmp CLOSE
:       rts

; uk_trk: the track at UB+X (its blocks at UB+X+1) read into uk_pg's pages
uk_trk: lda UB,x
        beq @r
        sta bt
        lda UB+1,x
        sta uk_n
        lda #0
        sta bs
@b:     lda uk_pg
        jsr bp_set
        jsr rd_blk
        jsr chk
        inc uk_pg
        inc bs
        lda bs
        cmp uk_n
        bcc @b
@r:     rts

; undo_get: DU.UNDO brought back (rx_get, to UB) and copied to RB, so a
; new copy can be kept before it is written; carry set: none (no REU, not
; kept, not ours)
undo_get:
        jsr rx_ok
        bne @no
        jsr uk_name
.ifdef DC_HOOK
        jsr uk_mark
.endif
        xcall "rx_get"
        bcs @no
        lda UB
        cmp #'D'
        bne @no
        lda UB+1
        cmp #'U'
        bne @no
        lda UB+2
        cmp #1
        bne @no
        ldx #>UB
        ldy #>RB
        lda #UB_PAGES
        sta uk_n
@pg:    stx bp+1
        sty np+1
        ldy #0
        sty bp
        sty np
:       lda (bp),y
        sta (np),y
        iny
        bne :-
        ldx bp+1
        ldy np+1
        inx
        iny
        dec uk_n
        bne @pg
        clc
        rts
@no:    sec
        rts

; undo_put: RB's blocks written back (the drive open, its disk read), each
; read again and compared (?VERIFY FAILED T S), then I0: N BLOCKS WRITTEN
undo_put:
        lda #0
        sta nwr
        lda #>RB+1
        sta uk_pg
        ldx #U_TRK
        jsr up_trk
        ldx #U_TRK2
        jsr up_trk
        jmp ds_i0
; up_trk: the track at RB+X, its blocks from uk_pg's pages
up_trk: lda RB,x
        beq @r
        sta bt
        lda RB+1,x
        sta uk_n
        lda #0
        sta bs
@b:     lda uk_pg
        jsr bp_set
        jsr wr_blk
        jsr chk
        inc nwr
        lda #>BLK2
        jsr bp_set
        jsr rd_blk
        jsr chk
        lda uk_pg
        sta np+1
        ldy #0
        sty np
:       lda (np),y
        cmp BLK2,y
        bne @vf
        iny
        bne :-
        beq @nx
@vf:    ldx #t_verify-dc_txt    ; ?VERIFY FAILED T S
        jsr dc_pr
        jsr pr_bts
@nx:    inc uk_pg
        inc bs
        lda bs
        cmp uk_n
        bcc @b
@r:     rts

; dc_pr: the text at dc_txt + X
dc_pr:  lda dc_txt,x
        beq :+
        jsr out
        inx
        bne dc_pr
:       rts

        .pushseg
        .segment "RODATA"
dc_txt:
t_chain:  .byte "?DIRECTORY CHAIN AT", 0
t_dblk:   .byte " DIRECTORY BLOCKS, ", 0
t_efree:  .byte " ENTRIES FREE", $0D, 0
t_verify: .byte "?VERIFY FAILED", 0
t_nochg:  .byte "NO CHANGE", $0D, 0
t_written: .byte " BLOCKS WRITTEN", $0D, 0
t_same:   .byte "?SAME BLOCKS: ", 0
t_bamfree: .byte "?FREE IN THE BAM:", 0
t_ok:     .byte "OK", $0D, 0
t_probs:  .byte " PROBLEMS", $0D, 0
t_nore:   .byte "NO UNDO COPY (NO REU)", $0D, 0
t_unot:   .byte "?UNDO COPY NOT KEPT", $0D, 0
        .assert * - dc_txt <= 256, error, "dc_txt: in 256 bytes"
t_notcbm: .byte "?NOT A 1541, 1571 OR 1581 DISK", 0
s_cmd:    .byte LF_CMD, LF_CMD2
t_uname:  .byte "DU.UNDO"
s_dat:    .byte LF_DAT, LF_DAT2

        .segment "BSS"
s_drv:   .res 2                 ; the drives: side 0, side 1 (COPY's)
c_cmd:   .res 1                 ; the side chosen: its channels, drive
c_dat:   .res 1
c_drv:   .res 1
cbuf:    .res 40                ; a command for the drive
cbl:     .res 1
cbh:     .res 1
bt:      .res 1                 ; a block: track, sector
bs:      .res 1
bi:      .res 1
kind:    .res 1                 ; the disk: 1 1541, 2 1571, 3 1581
dtrk:    .res 1
maxtrk:  .res 1
dirmax:  .res 1
noff:    .res 1
nblk:    .res 1                 ; the directory's blocks
endpg:   .res 1
dts_t:   .res 40
dts_s:   .res 40
lnk_t:   .res 40
lnk_s:   .res 40
dirty:   .res 40
o_used:  .res 2                 ; in ORD: after the used entries, the end
o_end:   .res 2
omode:   .res 1
opass:   .res 1
lab:     .res 16                ; a label
lablen:  .res 1
labb:    .res 16                ; the smallest so far
labbl:   .res 1
nwr:     .res 1
nbad:    .res 1
bk:      .res 1
bj:      .res 1
m_x:     .res 1
m_i:     .res 1
key:     .res 1                 ; the sort: 0 name, 1 type, 2 size
wk:      .res 2                 ; ord_sort
dash:    .res 1                 ; sep_make: the dashes each side
ga:      .res 2
gb:      .res 2
ins:     .res 2
ng:      .res 1
gi:      .res 1
gbest:   .res 1
g_lo:    .res 64
g_hi:    .res 64
g_done:  .res 64
dn_ok:   .res 1
cn:      .res 18                ; a disk's name and ID (confirm)
dc_dch:  .res 1                 ; 1: the data channel closed (dname)
uo_said: .res 1                 ; NO UNDO COPY said (0 at the start)
uk_pg:   .res 1                 ; the undo copy: a page, blocks
uk_n:    .res 1
        .popseg
