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
;
; N: before a word (or alone) chooses the drive; else DUP's own (FA, 8 if
; lower). Every verb that writes asks first, naming the drive and the
; disk ("SORT DRIVE 9, "NAME" ID? (Y/N)"; ask, confirm); /F (force): no
; question. The error channel is
; read after every command; an error is shown and the verb ends. The
; directory's blocks are read by U1 into ENT, each block's 8 entries in
; place; a new order is a list of entries (ORD), written back by B-P and
; U2 into the same blocks, only those that changed, each read again and
; compared, then I0. RUN/STOP is not looked at while it writes.
; ===========================================================================

        .include "sys.inc"
        .include "proginfo.inc"

.define DUP_VERSION "0.04"

HDR    = $3000                  ; the header block (1541: 18,0; 1581: 40,0)
BAM    = $3100                  ; the BAM, 2 blocks (1541: 18,0 again;
                                ;  1571: 18,0, 53,0; 1581: 40,1, 40,2)
BLK    = $3300                  ; a block built or read
BLK2   = $3400                  ; read back, to compare
ORD    = $3500                  ; the order: 2 bytes an entry (296)
ORD2   = $3800                  ; a new order made
ENT    = $3B00                  ; the directory's blocks, as read (37)

LF_DAT  = 2                     ; the data channel "#" (its secondary too)
LF_DAT2 = 3                     ;  (a second drive's: later)
LF_CMD  = 15                    ; the command channels
LF_CMD2 = 14

R_FL   = 0                      ; an entry in ENT: our flags (the link's
R_LL   = 1                      ;  bytes, kept in lnk_t, lnk_s): F_USED,
R_TYP  = 2                      ;  F_SEP, F_MARK; its label's length;
R_TS   = 3                      ;  the DOS's 30 bytes: the type, the first
R_NAME = 5                      ;  block, the name (16, $A0 after it),
R_SIZE = 30                     ;  the blocks
F_SEP  = $80
F_USED = $40
F_MARK = $20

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
rd_blk: lda #'1'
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
wr_blk: jsr cb_bp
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
@bad:   ldx #t_chain-t_msg      ; ?DIRECTORY CHAIN AT T S
        jsr msg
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
        ldx #t_verify-t_msg2    ; ?VERIFY FAILED T S
        jsr msg2
        jsr pr_bts
@nx:    inc bk
        jmp @b
@end:   lda nwr
        bne :+
        ldx #t_nochg-t_msg2     ; NO CHANGE
        jmp msg2
:       ldx #c_i0-t_cmds        ; the drive forgets the old directory
        jsr sendt
        jsr chk
        lda nwr
        jsr pr8
        ldx #t_written-t_msg2   ; 3 BLOCKS WRITTEN
        jmp msg2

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
@c:     lda c_dat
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

; confirm: " DRIVE 9, "NAME" ID? (Y/N)" (the name with dn_ok, from HDR);
; Y goes on, any other key: CANCELLED and abort. With /F: the line
; without the question, not asked
ask:    ldx #0                  ; the verb as typed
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
        jmp crlf
:       ldx #t_yn-t_msg         ; ? (Y/N)
        jsr msg
        lda #0
        sta NDX
:       jsr GETIN
        beq :-
        cmp #'Y'
        bne :+
        jsr out
        jmp crlf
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
        ldx #t_dblk-t_msg2
        jsr msg2
        jsr n_empty
        jsr pr24
        ldx #t_efree-t_msg2
        jmp msg2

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

; CHECK: the chain (dir_load), each directory block used in the BAM, two
; entries starting at the same block
v_check:
        jsr prep_dir
        lda #0
        sta nbad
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
        ldx #t_same-t_msg2
        jsr msg2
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
        ldx #t_dblk-t_msg2
        jsr msg2
        jsr n_empty
        jsr pr24
        ldx #t_efree-t_msg2
        jsr msg2
        lda nbad
        bne :+
        ldx #t_ok-t_msg2
        jmp msg2
:       jsr pr8
        ldx #t_probs-t_msg2
        jmp msg2
; ck_bam: block bt, bs used in the BAM, else ?FREE IN THE BAM: T S
ck_bam: jsr is_free
        beq :+
        inc nbad
        ldx #t_bamfree-t_msg2
        jsr msg2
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

; mv_build: the marked entries moved to op (in ORD): ORD2 made, copied
; back; then written
mv_build:
        lda op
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
        jsr g_copy
        jmp dir_save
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
        ldx #t_valid-t_msg
        jsr msg
        jsr confirm
        ldx #c_v0-t_cmds
        jsr sendt
        jmp pr_st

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

; pr8: A in decimal
pr8:    sta n24
        lda #0
        sta n24+1
        sta n24+2
        jmp pr24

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
        .word v_drive-1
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
          .byte "RENAME", 0, "DRIVE", 0, 0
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
t_chain:  .byte "?DIRECTORY CHAIN AT", 0
t_drive:  .byte " DRIVE ", 0
t_yn:     .byte "? (Y/N) ", 0
t_wcmd:   .byte "NSRCVB"            ; @: the commands that write, asked
t_cancel: .byte "CANCELLED", $0D, 0
t_notcbm: .byte "?NOT A 1541, 1571 OR 1581 DISK", 0
t_format: .byte "FORMAT", 0
t_valid:  .byte "VALIDATE", 0
t_scr:    .byte "SCRATCH ", 0
        .assert * - t_msg <= 256, error, "msg: the texts in 256 bytes"
t_msg2:
t_drv:    .byte "DRIVE ", 0
t_15:     .byte ": 15", 0
t_disk:   .byte " DISK, DOS ", 0
t_free:   .byte " BLOCKS FREE", $0D, 0
t_dblk:   .byte " DIRECTORY BLOCKS, ", 0
t_efree:  .byte " ENTRIES FREE", $0D, 0
t_verify: .byte "?VERIFY FAILED", 0
t_nochg:  .byte "NO CHANGE", $0D, 0
t_written: .byte " BLOCKS WRITTEN", $0D, 0
t_same:   .byte "?SAME BLOCKS: ", 0
t_bamfree: .byte "?FREE IN THE BAM:", 0
t_ok:     .byte "OK", $0D, 0
t_probs:  .byte " PROBLEMS", $0D, 0
t_bad:    .byte "?BAD ARGUMENT", $0D, 0
t_notype: .byte "?NOT REL OR DEL: ", 0
t_nofold: .byte "?NO FOLDER", $0D, 0
t_long:   .byte "?NAME TOO LONG", $0D, 0
t_full:   .byte "?DIRECTORY FULL", $0D, 0
        .assert * - t_msg2 <= 256, error, "msg2: the texts in 256 bytes"
t_kinds:  .byte "478"
s_cmd:    .byte LF_CMD, LF_CMD2
s_dat:    .byte LF_DAT, LF_DAT2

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
s_drv:   .res 2                 ; the drives: side 0, side 1 (COPY's)
c_cmd:   .res 1                 ; the side chosen: its channels, drive
c_dat:   .res 1
c_drv:   .res 1
cbuf:    .res 40                ; a command for the drive
cbl:     .res 1
cbh:     .res 1
obuf:    .res 2                 ; a name opened ("#")
obl:     .res 1
sbuf:    .res 40                ; the drive's answer
slen:    .res 1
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
nmatch:  .res 1
evec:    .res 2
newt:    .res 1
key:     .res 1
wk:      .res 2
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
