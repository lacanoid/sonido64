; ===========================================================================
; ishowspeed_d.inc - ISHOWSPEED's tests of 0.21, key D (docs/ISHOWSPEED.md,
; docs/FASTDISK.md): the Ultimate's software IEC drive asked for its files
; through the command interface, past the serial bus (target 5: $10 LOAD_SU,
; $11 LOAD_EX, $12 SAVE, $15 CHKIN, $16 CHKOUT). LOAD and SAVE are done by
; the Ultimate itself, by DMA with the C64 stopped.
;
; What does not fit in HICODE runs at $C000 to $C7FF (the program's letters
; have E; the DRIVERS after it left alone): in the file it lies where the
; test buffer is, and d_init copies it up first thing.
;
; Every test keeps 12 bytes (d_rec), a line of their own in the results,
; which tools/speedread.py puts into words:
;   0  the first command's status (0 right, $FF none)
;   1  LOAD_EX's status; NO FILE, OVER IT: the drive's error number
;   2  where the file ended in memory (2)
;   4  jiffies gone by while it ran (the C64 stopped: fewer than the time)
;   5  rounds that went wrong; the packets of a read; AT: 1 RAM, 2 the I/O
;   6  the first wrong byte's place (2), 8 what was there, 9 what should be
;      (FOLDER, IMAGE, $: 6 where the bus's LOAD ended)
;  10  how many were wrong (2)
; ===========================================================================

D_TARGET = 5                    ; the software IEC drive
D_ROUNDS = 50
D_RL     = 12                   ; d_rec's length
D_N      = T_NCON-T_URE         ; the tests here (the first: TO REU again)
D_KEEP   = TB+$200              ; (AT) what was there: the RAM, the I/O
D_TAB    = $A000                ; every test's bytes, then the first bad
                                ;  round's: under BASIC's ROM (#B), d_rd

.macro ldn lbl                  ; a name for the routines: A/Y, X long
        lda #<lbl
        ldy #>lbl
        ldx #.ident(.concat(.string(lbl), "_len"))
.endmacro

        .segment "HICODE"
; k_dir: the key D
k_dir:  ldx #T_URE
        lda #T_NCON
        jmp k_grp

; k_test: the button TEST: on the Ultimate's own drive, without a question,
; what FASTDISK.md asks: its files past the bus (U, D), and SAVE, LOAD,
; CHRIN and run64's folder and image over it, to compare; then sent
k_test: lda is_ult
        bne :+
        lda #<txt_noult
        ldy #>txt_noult
        jmp msg_e
:       lda UCI_IEC_ID
        jsr k_dsel
        lda drive
        cmp UCI_IEC_ID
        bne @r                  ; (not there: said)
        tax
        lda #1                  ; it may write its SPEEDTEST files
        sta perm,x
        ldx #T_UWR
        lda #T_NCON
        jsr k_mask
        lda #1
        ldx #2
:       sta rmask+T_SAVE,x      ; (and LOAD, READ PRG)
        dex
        bpl :-
        ldx #3
:       sta rmask+T_LFOLD,x
        dex
        bpl :-
        jsr run
        lda stopped
        bne @r
        jmp k_send
@r:     rts

; d_init: this file's code to $C000
d_init: ldx #>(__DCODE_SIZE__+255)
        ldy #0
@l:     lda __DCODE_LOAD__,y
@t:     sta __DCODE_RUN__,y
        iny
        bne @l
        inc @l+2
        inc @t+2
        dex
        bne @l
        rts

; d_note: (dt_ofn) the AT tests' note: where it went. X the test
d_note: cpx #T_DAT
        bcc @r
        cpx #T_DAT+2
        bcs @r
        lda res_xl,x
        lsr a
        lda #<txt_ram
        ldy #>txt_ram
        bcs :+
        lda #<txt_io
        ldy #>txt_io
:       jmp dt_txt
@r:     rts

; d_line: (write_res) test wr_i's 12 bytes, a line after its own
d_line: lda wr_i
        sec
        sbc #T_URE
        bcc @r
        cmp #D_N
        bcs @r
        ldx wr_i                ; (not run: nothing to say)
        ldy res_st,x
        cpy #RS_NA
        beq @r
        asl a
        asl a
        sta d_i
        asl a
        adc d_i
        sta d_i
        jsr ln_clr
        lda #'='
        jsr ln_chr
        lda #D_RL
        sta d_cl
@b:     lda #' '
        jsr ln_chr
        lda d_i
        jsr d_rd
        pha
        lsr a
        lsr a
        lsr a
        lsr a
        jsr @dig
        pla
        and #$0F
        jsr @dig
        inc d_i
        dec d_cl
        bne @b
        jmp ln_out
@dig:   cmp #10
        bcc :+
        adc #6
:       adc #'0'
        jmp ln_chr
@r:     rts

; d_view: page d_pg as the RAM and, under $E000, as the I/O: A 0 kept and
; cleared, 1 compared (d_rec+5: 1 in the RAM, 2 in the I/O: the colour
; RAM's four bits), 2 put back
d_view: sta d_op
        lda #0
        sta vp
        sta dp
        lda d_pg
        sta vp+1
        lda #>D_KEEP
        sta dp+1
        ldx #$34                ; RAM everywhere
        lda #1
        jsr @one
        lda d_pg
        cmp #$E0
        bcs @r
        inc dp+1
        ldx #$35                ; the I/O
        lda #2
@one:   sta d_bit
        ldy #0
        lda R6510
        pha
        sei
        stx R6510
        ldx d_op
        beq @keep
        dex
        beq @cmp
:       lda (dp),y
        sta (vp),y
        iny
        bne :-
        beq @out
@keep:  lda (vp),y
        sta (dp),y
        lda #0
        sta (vp),y
        iny
        bne @keep
        beq @out
@cmp:   lda (vp),y
        eor TB,y
        ldx d_bit
        cpx #1
        beq :+
        and #$0F
:       tax
        bne @out
        iny
        bne @cmp
        lda d_rec+5
        ora d_bit
        sta d_rec+5
@out:   pla
        sta R6510
        cli
@r:     rts

; d_sum: a sum of the buffer to ld_end that tells the order too
d_sum:  lda #0
        sta d_s
        sta d_s+1
        jsr x_tb0
        tay
@l:     lda vp
        cmp ld_end
        bne :+
        lda vp+1
        cmp ld_end+1
        beq @r
:       ldy #0
        lda (vp),y
        clc
        adc d_s
        sta d_s
        adc d_s+1
        sta d_s+1
        inc vp
        bne @l
        inc vp+1
        bne @l
@r:     rts

; d_cmp: the first wrong byte, and how many
d_cmp:  ldx #5
        lda #0
:       sta d_rec+6,x
        dex
        bpl :-
        jsr pat_start
@p:     ldy #0
@l:     tya
        clc
        adc pat
        cmp (vp),y
        beq @n
        tax
        lda d_rec+10
        ora d_rec+11
        bne :+
        stx d_rec+9
        sty d_rec+6
        lda (vp),y
        sta d_rec+8
        lda vp+1
        sec
        sbc #>TB
        sta d_rec+7
:       inc d_rec+10
        bne @n
        inc d_rec+11
@n:     iny
        bne @l
        jsr pat_next
        bne @p
        rts

; d_t0, d_t1: the time, and the jiffies meanwhile (A kept by d_t0)
d_t0:   pha
        lda TIME+2
        sta d_j
        pla
        jmp t_start
d_t1:   jsr t_stop
        lda TIME+2
        sec
        sbc d_j
        sta d_rec+4
        jmp take_cyc

        .segment "CODE"
; d_st: the status' first byte, $FF when there is none
d_st:   lda #$FF
        ldx uci_sn
        beq :+
        lda uci_st
:       tax
        rts

d_regs: lda d_na
        ldy d_ny
        ldx d_nx
        rts

        .segment "HICODE"
        .segment "DCODE"
; d_rd: D_TAB's byte A, from under BASIC (X, Y kept)
d_rd:   stx d_sx
        tax
        sei
        lda #$36
        sta R6510
        lda D_TAB,x
        pha
        lda #$37
        sta R6510
        pla
        cli
        ldx d_sx
        rts

; d_run: test ti, one of ours: its bytes cleared, run, its bytes kept
d_run:  ldx #D_RL-1
        lda #0
:       sta d_rec,x
        dex
        bpl :-
        jsr @call
        lda ti                  ; x 12
        sec
        sbc #T_URE
        asl a
        asl a
        sta d_i
        asl a
        adc d_i
        tay
        ldx #0
:       lda d_rec,x
        sta D_TAB,y
        iny
        inx
        cpx #D_RL
        bcc :-
        rts
@call:  lda ti
        sec
        sbc #T_URE
        asl a
        tax
        lda d_acts+1,x
        pha
        lda d_acts,x
        pha
        rts

d_acts: .word d_reu-1, d_ld-1, d_ld50-1, d_ldt-1, d_sav-1, d_over-1
        .word d_fold-1, d_img-1, d_pat-1, d_dir-1, d_none-1
        .word d_atio-1, d_atk-1, d_read-1, d_mid-1, d_wr-1
        .assert * - d_acts = D_N*2, error, "d_acts"

; d_need: the drive tested is the Ultimate's own, d_prg: and SPEEDTEST.PRG
; is there; else back from the test that asks, its result set
d_need: jsr d_ok
        bcs d_out
        rts
d_prg:  jsr d_ok
        bcs d_out
        jsr need_prg
        bcs d_out
        rts
d_out:  pla
        pla
        rts
d_ok:   lda is_ult
        beq :+
        lda drive
        cmp UCI_IEC_ID
        clc
        beq :++
:       lda #RS_NA
        sta t_st
        sec
:       rts

; d_go: the command A in us_cbuf, Y long; carry set: no answer
d_go:   sta us_cbuf+1
        sty d_cl
        lda #D_TARGET
        sta us_cbuf
        jsr uci_wait_idle
        bcs :+
        lda #<us_cbuf
        ldx #>us_cbuf
        ldy d_cl
        jmp uci_cmd
:       rts

; d_make: a command's parameters: addresses d_to, d_te, the name A/Y (X
; long); d_cl its length
d_make: sta cp
        sty cp+1
        stx d_cl
        ldy #0
        sty us_cbuf+2           ; (to the address given; no verify)
        sty us_cbuf+3
:       cpy d_cl
        beq :+
        lda (cp),y
        sta us_cbuf+8,y
        iny
        bne :-
:       tya
        clc
        adc #8
        sta d_cl
        ldx #3
:       lda d_to,x
        sta us_cbuf+4,x
        dex
        bpl :-
        rts

; d_tb: d_to, d_te the test buffer (A, X, Y kept)
d_tb:   pha
        lda #<TB
        sta d_to
        sta d_te
        .assert <TB = <TB_END, error, "d_tb"
        lda #>TB
        sta d_to+1
        lda #>TB_END
        sta d_te+1
        pla
        rts

; d_ltb: the file A/Y (X long) into the buffer; d_load: to d_to; timed.
; Carry set: an error (the result's: the status, 99 no answer)
d_ltb:  jsr d_tb
d_load: jsr d_make
        jsr d_t0
        lda #$10                ; LOAD_SU: opened
        ldy d_cl
        jsr d_go
        bcs @dead
        jsr d_st
        sta d_rec
        bne @err
        lda #$11                ; LOAD_EX: there, by the Ultimate
        ldy #4
        jsr d_go
        bcs @dead
        lda uci_st+1
        sta d_rec+2
        lda uci_st+2
        sta d_rec+3
        jsr d_st
        sta d_rec+1
        bne @err
        lda uci_sn              ; (the end said too?)
        cmp #3
        bcc @dead
        jsr d_t1
        lda d_rec+2
        sec
        sbc d_to
        pha
        lda d_rec+3
        sbc d_to+1
        tay
        pla
        ldx #0
        jsr set_n
        clc
        rts
@dead:  lda #99
@err:   pha
        jsr d_t1
        pla
; d_err: the result: error A
d_err:  sta t_x
        lda #RS_ERR
        sta t_st
        sec
        rts
; d_ver: did all 16 KB come, and each byte of it? (d_rec+2: the end)
d_ver:  lda d_rec+2
        cmp #<TB_END
        bne d_bad
        lda d_rec+3
        cmp #>TB_END
        bne d_bad
d_vb:   lda #0                  ; (the bytes alone)
        jsr verify
        lda t_st
        cmp #RS_BAD
        bne :+
d_bad:  lda #RS_BAD
        sta t_st
        jmp d_cmp
:       rts

; d_reu: TO REU once more (LOAD_REU), for its first wrong byte
d_reu:  jsr t_ure
        lda t_st
        cmp #RS_BAD
        bne :+
        jmp d_cmp
:       rts

; d_ld: 16 KB; d_pat: the same by a pattern
d_pat:  jsr d_prg
        jsr clear_buf
        ldn nm_pat
        jmp d_ld1
d_ld:   jsr d_prg
        jsr clear_buf
        ldn nm_prg
d_ld1:  jsr d_ltb
        bcs :+
        jmp d_ver
:       rts

; d_ld50, d_ldt: that so many times, at 1 MHz and at the turbo; cleared and
; checked at the turbo where there is one. The time: the last one's
d_ldt:  lda #15
        .byte $2C
d_ld50: lda #0
        sta d_ls
        jsr d_prg
        ldy #15
        jsr tb_find
        sta xt0
        bcs :+
        ldy #0
        lda d_ls
        beq :+
        lda #RS_NA
        sta t_st
        rts
:       sty d_tv
        lda #0
        sta d_bn
        lda #D_ROUNDS
        sta d_i
@l:     lda #15
        jsr @spd
        jsr clear_buf
        lda d_ls
        jsr @spd
        lda #RS_OK
        sta t_st
        ldn nm_prg
        jsr d_ltb
        php
        lda #15
        jsr @spd
        plp
        bcs @bad
        jsr d_ver
        lda t_st
        cmp #RS_OK
        beq @next
@bad:   lda d_bn                ; the first bad one's bytes are the ones kept
        bne :++
        ldx #D_RL-1
:       lda d_rec,x
        sta D_TAB+D_N*D_RL,x
        dex
        bpl :-
:       inc d_bn
        lda t_x
        cmp #99                 ; (no answer: no more)
        beq @end
@next:  lda STKEY
        cmp #$7F
        beq @stop
        dec d_i
        bne @l
@end:   lda #0
        sta t_x
        lda #RS_OK
        ldx d_bn
        beq @st
        ldx #D_RL-1
:       txa
        clc
        adc #D_N*D_RL
        jsr d_rd
        sta d_rec,x
        dex
        bpl :-
        lda d_bn
        sta d_rec+5
        lda #RS_BAD
        .byte $2C
@stop:  lda #RS_STOP
@st:    sta t_st
        lda xt0
@spd:   ldx d_tv
        beq :+
        sta TB_REG
:       rts

; d_sv: the buffer, filled with pattern A, saved as SPEEDTEST.DSV, timed.
; Carry set: no answer; else A (Z) the status
d_sv:   jsr fill
        ldn nm_dsv
        jsr d_tb
        jsr d_make
        jsr d_t0
        lda #$12
        ldy d_cl
        jsr d_go
        php
        jsr d_t1
        plp
        bcs :+
        jsr d_st
        sta d_rec
        clc
:       rts

; d_sav: saved directly, loaded over the bus: the same?
d_sav:  jsr d_need
        lda #0
        jsr d_sv
        bcs d_dead
        bne d_err2
        ldn nm_dsv
; d_back: the file A/Y (X long) loaded over the bus and checked, the time
; that of before
d_back: sta d_na
        sty d_ny
        stx d_nx
        ldx #3
:       lda t_cyc,x
        sta rp_cyc,x
        dex
        bpl :-
        jsr clear_buf
        jsr d_regs
        jsr load_buf
        bcs :++
        jsr d_vb
        ldx #3
:       lda rp_cyc,x
        sta t_cyc,x
        dex
        bpl :-
:       rts
d_dead: lda #99
d_err2: jmp d_err
; d_over: another pattern under the same name: refused, the old one there
d_over: jsr d_need
        lda #0
        jsr d_sv
        jsr read_status
        lda #1
        jsr d_sv
        bcs d_dead
        jsr read_status
        sta d_rec+1
        ldn nm_dsv
        jsr d_back
        lda t_st
        cmp #RS_OK
        bne :+
        lda d_rec               ; (it said it did)
        bne :+
        lda #RS_BAD
        sta t_st
:       rts

; d_fold, d_img, d_dir: run64's folder, the image in it, the directory: the
; same bytes as over the bus?
d_fold: jsr d_need
        jsr x_fold
        jmp d_same
d_dir:  jsr d_need
        ldn nm_ddir
        jmp d_same
d_img:  jsr d_need
        jsr x_img
d_same: sta d_na
        sty d_ny
        stx d_nx
        jsr load_buf
        bcs @r
        jsr d_sum
        ldx #3
:       lda ld_end,x            ; (and d_s after it)
        sta d_s2,x
        dex
        bpl :-
        jsr clear_buf
        jsr d_regs
        jsr d_ltb
        bcs @r
        lda d_s2
        sta d_rec+6
        lda d_s2+1
        sta d_rec+7
        lda d_rec+2
        sta ld_end
        lda d_rec+3
        sta ld_end+1
        jsr d_sum
        ldx #3
:       lda ld_end,x
        cmp d_s2,x
        bne @bad
        dex
        bpl :-
@r:     rts
@bad:   lda #RS_BAD
        sta t_st
        rts

; d_none: a file that is not there: status 1, at once
d_none: jsr d_need
        ldn nm_none
        jsr d_ltb
        lda #RS_BAD
        bcc @st
        lda d_rec
        cmp #1
        bne @r
        jsr read_status         ; (what the error channel says of it)
        sta d_rec+1
        lda #0
        sta t_x
        lda #RS_OK
@st:    sta t_st
@r:     rts

; d_atio, d_atk: 256 bytes to $D800, to $F100: into the RAM under it, or
; into the I/O? What was there is kept and put back
d_atio: lda #$D8
        .byte $2C
d_atk:  lda #$F1
        sta d_pg
        jsr d_need
        lda #1                  ; the file, over the bus
        jsr fill
        ldn nm_sml
        jsr set_nam
        lda #1
        ldx drive
        ldy #0
        jsr SETLFS
        lda #<TB
        sta cp
        lda #>TB
        sta cp+1
        lda #cp
        ldx #<TB
        ldy #>TB+1
        jsr SAVE
        jsr read_status
        bcc :+
        cmp #63                 ; (there from the test before)
        beq :+
        jmp test_err
:       lda #0                  ; kept, and emptied
        jsr d_view
        lda #0
        sta d_to
        lda d_pg
        sta d_to+1
        ldn nm_sml
        jsr d_load
        php
        lda #1                  ; where is it?
        jsr d_view
        lda #2                  ; put back
        jsr d_view
        plp
        bcs @r
        lda d_rec+5
        sta t_x
        bne @r
        lda #RS_BAD
        sta t_st
@r:     rts

; d_open: the file A/Y (X long) opened over the bus on channel 2, timed
; from here; carry set: an error (the result's)
d_open: jsr d_t0
        jsr set_nam
        lda #LF_FILE
        ldx drive
        ldy #LF_FILE
        jsr SETLFS
        jsr OPEN
        bcc :+
d_oerr: jsr close_f
        jsr read_status
        jsr test_err
        sec
:       rts

; d_talk: CHKIN of channel 2 through the interface: its first bytes there.
; Carry set: no answer
d_talk: jsr uci_wait_idle
        bcs :++
        ldx #0
:       lda d_tkc,x
        sta UCI_CMD
        inx
        cpx #4
        bcc :-
        lda #UCI_PUSH
        sta UCI_CTRL
        jmp uci_wait
:       rts
d_tkc:  .byte D_TARGET, $15, LF_FILE, 0

; d_rest: the channel to its end into vp, never past the buffer
d_rest: jsr uci_wait
        bcs @lost
        ldy #0
@b:     lda UCI_STATUS
        bpl @e
        lda UCI_DATA
        ldx vp+1
        cpx #>TB_END
        bcs @more
        sta (vp),y
        inc vp
        bne @b
        inc vp+1
        bne @b
@more:  lda #1                  ; (more than there should be)
        sta vp
        bne @b
@e:     inc d_rec+5
        beq @lost               ; (255 packets: it does not end)
        jsr x_acc
        beq d_rest
        clc
        rts
@lost:  jsr x_abort
        sec
        rts

; d_read: SPEEDTEST.PRG opened over the bus, read through the interface;
; d_mid: its first 100 bytes over the bus, the rest through the interface
d_mid:  lda #100
        .byte $2C
d_read: lda #0
        sta d_cnt
        jsr d_prg
        jsr clear_buf
        ldn nm_rprg
        jsr d_open
        bcs d_rx
        jsr x_tb0
        lda d_cnt
        beq @all
        sta vp
        ldx #LF_FILE
        jsr CHKIN
        bcs @no
        jsr CHRIN               ; (its address left out)
        jsr CHRIN
        lda #0
        sta d_i
:       jsr CHRIN
        ldx d_i
        sta TB,x
        inc d_i
        dec d_cnt
        bne :-
        jsr CLRCHN
        jsr d_talk
        bcs d_tail
        bcc @rest
@no:    jmp d_oerr
@all:   jsr d_talk
        bcs d_tail
        lda UCI_STATUS          ; (here too)
        bpl @rest
        lda UCI_DATA
        lda UCI_DATA
@rest:  jsr d_rest
d_tail: php                     ; closed, the time, all there?
        jsr close_f
        jsr d_t1
        plp
        bcc :+
        jmp d_dead
:       lda vp
        sta d_rec+2
        sec
        sbc #<TB
        pha
        lda vp+1
        sta d_rec+3
        sbc #>TB
        tay
        pla
        ldx #0
        jsr set_n
        jsr read_status
        bcc :+
        jmp test_err
:       jmp d_ver
d_rx:    rts

; d_wr: a file opened over the bus, written through the interface in
; commands of 256 bytes; read back over the bus
d_wr:   jsr d_need
        lda #0
        jsr fill
        ldn nm_dwr
        jsr d_open
        bcs d_rx
        jsr x_tb0
        jsr @chk                ; its address first
        bcs @no
        lda vp
        sta UCI_CMD
        lda vp+1
        sta UCI_CMD
        jsr x_push
        bcs @no
@c:     jsr @chk
        bcs @no
        ldy #0
:       lda (vp),y
        sta UCI_CMD
        iny
        bne :-
        jsr x_push
        bcs @no
        inc vp+1
        lda vp+1
        cmp #>TB_END
        bcc @c
        jsr close_f
        jsr d_t1
        jsr read_status
        bcc :+
        jmp test_err
:       ldn nm_dwrp
        jmp d_back
@no:    jsr close_f
        jsr d_t1
        jmp x_err
@chk:   jsr uci_wait_idle       ; CHKOUT of channel 2 begun
        bcs :++
        ldx #0
:       lda d_wrc,x
        sta UCI_CMD
        inx
        cpx #4
        bcc :-
        clc
:       rts
d_wrc:  .byte D_TARGET, $16, LF_FILE, 0

        fname nm_pat, "0:SPEEDTEST.P*"
        fname nm_dsv, "0:SPEEDTEST.DSV"
        fname nm_sml, "0:SPEEDTEST.SML"
        fname nm_dwr, "0:SPEEDTEST.DWR,P,W"
nm_dwrp = nm_dwr
nm_dwrp_len = nm_dwr_len-4
        fname nm_ddir, "$:SPEEDTEST*"
        fname nm_none, "0:NO SUCH FILE"
txt_ram: .byte "RAM", 0
txt_io:  .byte "I/O", 0

        .segment "BSS"
d_rec:   .res D_RL              ; the running test's bytes
d_to:    .res 2                 ; (d_make: d_to, d_te together)
d_te:    .res 2
d_s2:    .res 4                 ; the bus's ld_end and d_s
d_cl:    .res 1
d_j:     .res 1
d_i:     .res 1
d_bn:    .res 1
d_ls:    .res 1                 ; the speed of the loads
d_tv:    .res 1                 ; 15: there is a turbo
d_na:    .res 1
d_ny:    .res 1
d_nx:    .res 1
d_pg:    .res 1
d_op:    .res 1
d_bit:   .res 1
d_cnt:   .res 1
d_sx:    .res 1
        .segment "HICODE"
