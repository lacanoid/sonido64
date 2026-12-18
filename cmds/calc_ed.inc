; ===========================================================================
; calc_ed.inc - CALC's program editor (0.08; docs/CALC.md, The program
; editor): PRGM mode on the whole screen
;
; F6 shows it (PRGM mode on), F6 again the six-step window and the keypad,
; F5 leaves PRGM mode. The keys are recorded as in PRGM mode (prg_insert);
; besides: a step typed by its name (`:`, a parser over the actions'
; names, calc_tab.inc), C= G to a label, a step number or a step found by
; its name, a block (C= M and the current step: C= X C= C DEL, C= V puts
; the last cut or copied after the current step), C= Z undo (and redo: the
; program and the copy before the last edit are swapped), F2 runs from the
; current step, F4 does it (SST) with the stack beside the listing.
;
;  0  title bar
;  1  the modes
;  2-21  the listing (20 steps), col 25 its scroll bar; cols 27-39 the
;        stack X Y Z T, LAST X, I (a label and its value each) and the
;        editor's keys (rows 14-21, clickable)
;  22-23 the keys' lines, 24 the status line
; ===========================================================================

ED_ROW  = 2                     ; the listing's first row
ED_N    = 20                    ; its rows
ED_SB   = 25                    ; the scroll bar's column
ED_TRK  = ED_N - 2              ; its track's cells
ED_PX   = 27                    ; the panel's column
ED_PW   = 13                    ;  its width
ED_PK   = 14                    ; the panel's keys: rows 14-21
TMAX    = 16                    ; a step's name typed
KEY_F2  = $89
KEY_F4  = $8A
KEY_F6  = $8B
KEY_LEFT  = $9D
KEY_RIGHT = $1D
KEY_HOME  = $13
KEY_CLR   = $93
KEY_CBM_G = $A5
KEY_CBM_M = $A7
KEY_CBM_X = $BD
KEY_CBM_C = $BC
KEY_CBM_V = $BE
KEY_CBM_Z = $AD
UB_LEN  = 4 + MAXSTEP*2         ; plen, pc, the steps (undo)
PC_N    = 5*SLOT + NREGS*SLOT   ; the panel's cache: the stack, the registers
PS_N    = PC_N + 11             ;  and the modes, ERROR, RUNNING

; ---------------------------------------------------------------------------
; The keys

; ed_key: the key kc (A): carry set when the editor took it. F6 and C= Z
; in any mode (C= Z: PRGM mode), the rest in the editor
ed_key: cmp #KEY_F6
        bne @z
        jsr end_entry
        lda #0
        sta emark
        lda prgm                ; off: PRGM mode and the editor
        bne :+
        lda #1
        sta prgm
        sta edit
        bne @scr
:       lda edit
        eor #1
        sta edit
@scr:   jsr draw_screen
        sec
        rts
@z:     cmp #KEY_CBM_Z
        bne :+
        ldx prgm
        beq @no
        jsr ed_undo
        sec
        rts
:       ldx edit
        beq @no
        cmp #KEY_DEL            ; DEL, the back arrow: a block marked: out
        beq :+
        cmp #KEY_BACK
        bne @t
:       ldx emark
        beq @no
        jsr ed_delblk
        sec
        rts
@t:     ldx #NEK-1
:       cmp ek_key,x
        beq @go
        dex
        bpl :-
@no:    clc
        rts
@go:    jsr @call
        sec
        rts
@call:  lda ek_hi,x
        pha
        lda ek_lo,x
        pha
        rts

.define EK_DO ed_run-1, ed_sst-1, ed_tprompt-1, ed_gprompt-1, ed_mark-1, ed_cut-1, ed_copy-1, ed_paste-1, ed_pgup-1, ed_pgdn-1, ed_home-1, ed_end-1
ek_key: .byte KEY_F2, KEY_F4, ':', KEY_CBM_G, KEY_CBM_M, KEY_CBM_X, KEY_CBM_C, KEY_CBM_V
        .byte KEY_LEFT, KEY_RIGHT, KEY_HOME, KEY_CLR
NEK = * - ek_key
ek_lo:  .lobytes EK_DO
ek_hi:  .hibytes EK_DO           ; (the addresses - 1: rts goes there)

; ed_run: F2, R/S: the program runs from the current step
ed_run: jsr end_entry
        lda #0
        sta rsp
        lda #1
        sta running
        rts

; ed_sst: F4, SST: the current step done, the next current
ed_sst: lda #1
        sta running
        jsr step1
        lda #0
        sta running
        sta pse_t
        rts

; ed_tprompt, ed_gprompt: the status line asks for a step's name (3), or
; where to go (4)
ed_tprompt:
        lda #3
        .byte $2C
ed_gprompt:
        lda #4
        sta nmode
        lda #0
        sta tlen
        sta ebad
        jmp end_entry

; ed_mark: C= M: the block's first end (the current step the other), or
; no block
ed_mark:
        lda emark
        eor #1
        sta emark
        lda pc
        sta emk
        lda pc+1
        sta emk+1
        rts

; ed_pgup, ed_pgdn (CRSR left, right): a page; ed_home, ed_end: the top,
; the last step
ed_pgup:
        lda pc
        sec
        sbc #ED_N
        tax
        lda pc+1
        sbc #0
        bcs pc_xa
ed_home:
        lda #0
        tax
pc_xa:  stx pc
        sta pc+1
        rts
ed_pgdn:
        lda pc
        clc
        adc #ED_N
        sta tt
        lda pc+1
        adc #0
        sta tt+1
        lda plen                ; past the last: the last
        cmp tt
        lda plen+1
        sbc tt+1
        bcc ed_end
        ldx tt
        lda tt+1
        jmp pc_xa
ed_end: ldx plen
        lda plen+1
        jmp pc_xa

; free_tt: tt = the steps free
free_tt:
        lda #<MAXSTEP
        sec
        sbc plen
        sta tt
        lda #>MAXSTEP
        sbc plen+1
        sta tt+1
        rts

; ---------------------------------------------------------------------------
; Blocks, undo

; ed_blk: eblo, ebhi = the block (the mark and the current step, else the
; current step), step 0 left out; bn16 its steps; carry set: none
ed_blk: lda pc
        ldx pc+1
        sta eblo
        stx eblo+1
        sta ebhi
        stx ebhi+1
        lda emark
        beq @z
        lda emk                 ; the mark before pc: eblo; after: ebhi
        cmp pc
        lda emk+1
        sbc pc+1
        bcs :+
        lda emk
        sta eblo
        lda emk+1
        sta eblo+1
        jmp @z
:       lda emk
        sta ebhi
        lda emk+1
        sta ebhi+1
@z:     lda eblo                 ; step 0: from 1
        ora eblo+1
        bne :+
        inc eblo
:       lda ebhi                 ; bn16 = ebhi - eblo + 1
        sec
        sbc eblo
        sta bn16
        lda ebhi+1
        sbc eblo+1
        sta bn16+1
        bcc @none
        inc bn16
        bne :+
        inc bn16+1
:       clc
        rts
@none:  sec
        rts

; eblo_zp: zp = the place of step eblo; mvn = bn16 * 2
eblo_zp: lda eblo
        sec
        sbc #1
        sta tt
        lda eblo+1
        sbc #0
        sta tt+1
        jsr sp_tt
        lda bn16
        asl a
        sta mvn
        lda bn16+1
        rol a
        sta mvn+1
        rts

; ed_copy: C= C: the block into the clipboard
ed_copy:
        jsr ed_blk
        bcs ed_r
        jsr eclip_in
        lda #0
        sta emark
        lda #<txt_copied
        ldy #>txt_copied
        jmp msg
ed_r:   rts

eclip_in:
        jsr eblo_zp
        lda bn16
        sta clen
        lda bn16+1
        sta clen+1
        lda #<eclip
        sta zq
        lda #>eclip
        sta zq+1
        jmp mv_asc

; ed_cut: C= X: the block into the clipboard and out
ed_cut: jsr ed_blk
        bcs ed_r
        jsr eclip_in
        lda #<txt_cut
        ldy #>txt_cut
        jsr msg
        jmp blk_out

; ed_delblk: DEL with a block marked: it goes
ed_delblk:
        jsr ed_blk
        bcs ed_r
; blk_out: the steps eblo-ebhi taken out, the one before them current
blk_out:
        jsr ed_snap
        jsr eblo_zp              ; zq = eblo's place, zp = after ebhi
        lda zp
        sta zq
        clc
        adc mvn
        sta zp
        lda zp+1
        sta zq+1
        adc mvn+1
        sta zp+1
        lda plen                ; the bytes after ebhi: (plen - ebhi) * 2
        sec
        sbc ebhi
        sta mvn
        lda plen+1
        sbc ebhi+1
        sta mvn+1
        asl mvn
        rol mvn+1
        jsr mv_asc
        lda plen
        sec
        sbc bn16
        sta plen
        lda plen+1
        sbc bn16+1
        sta plen+1
        lda eblo
        sec
        sbc #1
        sta pc
        lda eblo+1
        sbc #0
        sta pc+1
        rts

; ed_paste: C= V: the clipboard put in after the current step (full:
; ERROR 4); the last step put in current
ed_paste:
        lda clen
        ora clen+1
        bne :+
        rts
:
        lda plen
        clc
        adc clen
        tax
        lda plen+1
        adc clen+1
        cpx #<(MAXSTEP+1)
        sbc #>(MAXSTEP+1)
        bcc :+
        ldx #4
        jmp calc_err
:       jsr ed_snap
        lda plen                ; zp = the end, zq = the end + clen*2
        sta tt
        lda plen+1
        sta tt+1
        jsr sp_tt
        lda clen
        asl a
        sta bn16
        lda clen+1
        rol a
        sta bn16+1
        lda zp
        clc
        adc bn16
        sta zq
        lda zp+1
        adc bn16+1
        sta zq+1
        jsr mv_n                ; the steps after pc up
        jsr mv_desc
        lda pc                  ; the clipboard to step pc+1's place
        sta tt
        lda pc+1
        sta tt+1
        jsr sp_tt
        lda zp
        sta zq
        lda zp+1
        sta zq+1
        lda #<eclip
        sta zp
        lda #>eclip
        sta zp+1
        lda bn16
        sta mvn
        lda bn16+1
        sta mvn+1
        jsr mv_asc
        lda plen
        clc
        adc clen
        sta plen
        lda plen+1
        adc clen+1
        sta plen+1
        lda pc
        clc
        adc clen
        sta pc
        lda pc+1
        adc clen+1
        sta pc+1
        lda #<txt_pasted
        ldy #>txt_pasted
        jmp msg

; mv_asc: mvn bytes from zp to zq, upwards (zq below zp); mv_desc: the
; mvn bytes below zp to below zq, downwards (zq above zp)
mv_asc: ldy #0
@l:     lda mvn
        ora mvn+1
        beq @r
        lda (zp),y
        sta (zq),y
        inc zp
        bne :+
        inc zp+1
:       inc zq
        bne :+
        inc zq+1
:       jsr dec_mvn
        jmp @l
@r:     rts
mv_desc:
        ldy #0
@l:     lda mvn
        ora mvn+1
        beq @r
        lda zp
        bne :+
        dec zp+1
:       dec zp
        lda zq
        bne :+
        dec zq+1
:       dec zq
        lda (zp),y
        sta (zq),y
        jsr dec_mvn
        jmp @l
@r:     rts

; ed_snap: before an edit: the program (plen, pc, the steps) copied for
; undo; the block let go. ed_undo: C= Z: the copy and the program swapped
; (C= Z again: redo)
ed_snap:
        lda #0
        sta emark
        lda usoff               ; (a typed line: one undo for all of it)
        bne ed_r2
        lda #1
        sta uvalid
        lda #0
        .byte $2C
ed_swap:
        lda #1
        sta ex_sw
        lda plen                ; mvn = 4 + 2 * the longer of the two
        ldx plen+1
        cmp ubuf
        tay
        txa
        sbc ubuf+1
        bcs :+
        ldy ubuf
        ldx ubuf+1
:       tya
        asl a
        sta mvn
        txa
        rol a
        sta mvn+1
        lda mvn
        clc
        adc #4
        sta mvn
        bcc :+
        inc mvn+1
:       lda #<plen
        sta zp
        lda #>plen
        sta zp+1
        lda #<ubuf
        sta zq
        lda #>ubuf
        sta zq+1
        ldy #0
@l:     lda mvn+1               ; a whole page left, or up to the rest
        bne :+
        cpy mvn
        beq ed_r2
:       lda (zp),y
        ldx ex_sw
        beq @c
        tax
        lda (zq),y
        sta (zp),y
        txa
@c:     sta (zq),y
        iny
        bne @l
        inc zp+1
        inc zq+1
        dec mvn+1
        jmp @l
ed_r2:  rts
ed_undo:
        lda uvalid
        bne :+
        lda #<txt_noundo
        ldy #>txt_noundo
        jmp msg
:       lda #0
        sta emark
        jsr end_entry
        jsr ed_swap
        lda #<txt_undone
        ldy #>txt_undone
        jmp msg

; ---------------------------------------------------------------------------
; A step by its name: the status line's prompt (nmode 3: a step put in,
; the prompt stays for the next; 4: where to go)

; ed_nkey: a key while it is typed (name_key, calc_prg.inc)
ed_nkey:
        lda kc
        cmp #KEY_RETURN
        beq @go
        cmp #KEY_STOP
        beq @close
        cmp #KEY_DEL
        beq @del
        cmp #KEY_BACK
        beq @del
        cmp #$C1                ; shifted letters: as the plain ones
        bcc :+
        cmp #$DB
        bcs @r
        and #$7F
:       cmp #$20
        bcc @r
        cmp #$60
        bcs @r
        ldx tlen
        cpx #TMAX
        bcs @r
        sta tbuf,x
        inc tlen
        lda #0
        sta ebad
        lda #1                  ; (show: the status line only)
        sta quick
@r:     rts
@del:   lda #1
        sta quick
        lda #0
        sta ebad
        lda tlen
        beq @r
        dec tlen
        rts
@go:    lda tlen
        beq @close
        lda nmode
        cmp #4
        beq @goto
        jsr ed_typed
        bcc :+
        lda #1                  ; not a step: said, kept to be put right
        sta ebad
        rts
:       lda #0
        sta tlen
        rts
@goto:  jsr @close
        jmp ed_goto
@close: lda #0
        sta nmode
        sta ebad
        rts

; ed_nstat: the status line while it is typed
ed_nstat:
        ldx nmode
        lda ebad
        beq :+
        ldx #5
:       lda tp_lo-3,x
        ldy tp_hi-3,x
        jsr pr
        ldy #0
:       cpy tlen
        beq :+
        lda tbuf,y
        jsr putch
        iny
        bne :-
:       lda #'_'
        jmp putch
tp_lo:  .byte <txt_tstep, <txt_tgo, <txt_tbad
tp_hi:  .byte >txt_tstep, >txt_tgo, >txt_tbad

; ed_typed: tbuf as a step (or a number: its digits) put in after the
; current one; carry set: not a step
ed_typed:
        jsr tb_end
        ldy #0                  ; a number (2 characters or more): digits
@n:     lda tbuf,y
        beq @num
        cmp #'.'
        beq :+
        jsr dig_of
        bcs @name
        cmp #10
        bcs @name
:       iny
        bne @n
@num:   cpy #2
        bcc @name
        jsr ed_snap
        inc usoff
        ldy #0
@d:     sty tpos
        lda tbuf,y
        beq @dn
        ldx #A_DOT
        cmp #'.'
        beq :+
        and #$0F
        clc
        adc #A_D0
        tax
:       stx act
        lda #0
        sta arg
        jsr prg_insert
        ldy tpos
        iny
        bne @d
@dn:    lda #0
        sta usoff
        clc
        rts
@name:  lda #0
        sta pfind
        jsr ed_parse
        bcs :+
        jsr prg_insert
        clc
:       rts

; tb_end: tbuf ended with a 0
tb_end: ldx tlen
        lda #0
        sta tbuf,x
        rts

; ed_goto: C= G: a label (one character, 0-9 A-F), a step (digits: 2 or
; 3, or a point first), a step found by its name (after the current one,
; round from the top; the argument may be left out: any); GTO n, GSB n:
; to their label
ed_goto:
        jsr tb_end
        lda tlen
        cmp #1
        bne @step
        lda tbuf
        jsr dig_of
        bcs @find
@lbl:   ldx #0
        stx s_wild
        sta s_arg
        lda #A_LBL
        sta s_act
        jsr srch_pc
        bcc @to
        lda #<txt_nolbl
        ldy #>txt_nolbl
        jmp msg
@to:    lda tt
        sta pc
        lda tt+1
        sta pc+1
        rts
@step:  ldy #0                  ; digits (a point first: skipped)
        lda tbuf
        cmp #'.'
        bne :+
        iny
:       sty tpos
        lda #0
        sta gstep
        sta gstep+1
@sd:    lda tbuf,y
        beq @sn
        jsr dig_of
        bcs @find
        cmp #10
        bcs @find
        jsr gstep_add
        inc tpos
        ldy tpos
        bne @sd
@sn:    lda plen                ; gstep <= plen
        cmp gstep
        lda plen+1
        sbc gstep+1
        bcs :+
        lda #<txt_nostep
        ldy #>txt_nostep
        jmp msg
:       lda gstep
        sta pc
        lda gstep+1
        sta pc+1
        rts
@find:  lda #1
        sta pfind
        jsr ed_parse
        bcc :+
        lda #<txt_tbad2
        ldy #>txt_tbad2
        jmp msg
:       lda pwild
        sta s_wild
        bne @f
        lda act                 ; GTO n, GSB n: to the label
        cmp #A_GTO
        beq :+
        cmp #A_GSB
        bne @f
:       lda arg
        cmp #16
        bcs @f
        jmp @lbl
@f:     lda act
        sta s_act
        lda arg
        sta s_arg
        jsr srch_pc
        bcs :+
        jmp @to
:
        lda #<txt_nofind
        ldy #>txt_nofind
        jmp msg

srch_pc:
        ldx pc
        ldy pc+1
        jmp st_srch

; ed_parse: tbuf (0 at its end) as a step: act, arg; carry set: none.
; An action's name as the keypad shows it (either case; a symbol as one
; of its spellings, gx_tab), or an alias (al_tab), then its argument as
; typed after STO, LBL, FIX ... (spaces between them left out). pfind 1:
; the argument may be left out (pwild 1)
ed_parse:
        lda #0
        sta pwild
        ldx #0                  ; the aliases: the whole of it
@al:    lda al_tab,x
        beq @acts
        sta act
        inx
        ldy #0
:       lda al_tab,x
        cmp tbuf,y
        bne @askip
        inx
        iny
        cmp #0
        bne :-
        lda #0
        sta arg
        clc
        rts
@askip: lda al_tab,x
        inx
        cmp #0
        bne @askip
        beq @al
@acts:  ldx #1
@a:     stx pa
        lda act_fl,x
        and #AF_NOREC
        bne @next
        jsr nm_match
        bcs @next
        jsr p_arg
        bcc @ok
@next:  ldx pa
        inx
        cpx #NACTS
        bne @a
        sec
        rts
@ok:    lda pa
        sta act
        clc
        rts

; nm_match: the name of the action pa at the start of tbuf: carry clear,
; pp past it
nm_match:
        lda pa
        jsr aname_ptr
        lda #0
        sta pp
        sta pnx
@c:     ldy pnx
        cpy #4
        beq @end
        lda (zq),y
        cmp #' '
        beq @end
        cmp #$20
        bcc @gl
        cmp #$61                ; (lower case: as upper)
        bcc :+
        cmp #$7B
        bcs :+
        and #$DF
:       ldy pp
        cmp tbuf,y
        bne @no
        inc pp
@nx:    inc pnx
        bne @c
@end:   clc
        rts
@no:    sec
        rts
@gl:    sta pg                  ; a symbol: one of its spellings
        ldx #0
@e:     lda gx_tab,x
        beq @no
        inx
        cmp pg
        bne @skip
        ldy pp
@s:     lda gx_tab,x
        beq @hit
        cmp tbuf,y
        bne @skip
        inx
        iny
        bne @s
@hit:   sty pp
        jmp @nx
@skip:  lda gx_tab,x
        inx
        cmp #0
        bne @skip
        beq @e

; p_arg: tbuf from pp: the argument of the action pa (into arg) and the
; end; carry set: not
p_arg:  lda #0
        sta arg
        jsr p_sp
        ldx pa
        lda act_fl,x
        and #AF_ARG
        bne @arg
@end:   ldy pp
        lda tbuf,y
        bne @bad
        clc
        rts
@bad:   sec
        rts
@arg:   sta pk
        ldy pp
        lda tbuf,y
        bne :+
        lda pfind               ; (finding: any argument)
        beq @bad
        inc pwild
        clc
        rts
:       lda pk
        cmp #AK_REG
        beq @reg
        cmp #AK_DIG
        beq @dig
        lda tbuf,y              ; a label: 0-9 A-F; I (not LBL I)
        cmp #'I'
        bne :+
        lda pa
        cmp #A_LBL
        beq @bad
        lda #16
        bne @v
:       jsr dig_of
        bcs @bad
@v:     sta arg
        inc pp
        jmp @end
@dig:   lda tbuf,y
        jsr dig_of
        bcs @bad
        cmp #10
        bcs @bad
        bcc @v
@bad2:  sec
        rts
@reg:   lda tbuf,y
        ldx #3                  ; + - * / first
:       cmp ops_c,x
        beq @op
        dex
        bpl :-
        bmi @rn
@op:    inx
        txa
        asl a
        asl a
        asl a
        asl a
        asl a
        sta arg
        inc pp
        jsr p_sp
        lda tbuf,y
@rn:    cmp #'.'
        bne :+
        iny
        lda tbuf,y
        jsr dig_of
        bcs @bad2
        cmp #10
        bcs @bad2
        adc #10
        bne @rv
:       cmp #'I'
        bne :+
        lda #REG_I
        bne @rv
:       cmp #'('
        bne :+
        lda tbuf+1,y
        cmp #'I'
        bne @bad2
        lda tbuf+2,y
        cmp #')'
        bne @bad2
        iny
        iny
        lda #REG_I+1
        bne @rv
:       jsr dig_of
        bcs @bad2
        cmp #10
        bcs @bad2
@rv:    ora arg
        sta arg
        iny
        sty pp
        jmp @end

; p_sp: pp past spaces (Y = pp)
p_sp:   ldy pp
:       lda tbuf,y
        cmp #' '
        bne :+
        iny
        bne :-
:       sty pp
        rts

; st_srch: tt = the first step after step X/Y (round from the top) that
; is s_act with the argument s_arg (s_wild: any); carry set: none
st_srch:
        stx tt                  ; tt: the index of the step after
        sty tt+1
        lda plen
        sta mvn
        lda plen+1
        sta mvn+1
@n:     lda mvn
        ora mvn+1
        beq @no
        lda tt                  ; past the last: the first
        cmp plen
        lda tt+1
        sbc plen+1
        bcc :+
        lda #0
        sta tt
        sta tt+1
:       jsr sp_tt
        inc tt
        bne :+
        inc tt+1
:       ldy #0
        lda (zp),y
        cmp s_act
        bne @x
        lda s_wild
        bne @y
        iny
        lda (zp),y
        cmp s_arg
        beq @y
@x:     jsr dec_mvn
        jmp @n
@y:     clc
        rts
@no:    sec
        rts

; ---------------------------------------------------------------------------
; The screen

; ed_frame: the editor's own (draw_screen: after the title bar): the
; panel's labels and keys, the keys' lines
ed_frame:
        lda #0                  ; (the panel drawn again)
        sta pvalid
        ldx #0
@l:     stx si
        lda pl_row,x
        tax
        ldy #ED_PX
        jsr at
        lda c_paper
        sta pcol
        ldx si
        lda pl_lo,x
        ldy pl_hi,x
        jsr pr_keys
        ldx si
        inx
        cpx #NPL
        bne @l
        ldx #ROW_HELP
        ldy #0
        jsr at
        lda #<txt_ehelp1
        ldy #>txt_ehelp1
        jsr pr_keys
        ldx #ROW_HELP+1
        ldy #0
        jsr at
        lda #<txt_ehelp2
        ldy #>txt_ehelp2
        jmp pr_keys

; draw_edit: the listing, its scroll bar, the stack (show)
draw_edit:
        jsr ed_list
        jsr ed_sbar
; ed_panel: X Y Z T, LAST X, I: each right on the row below its label
ed_panel:
        ldx #0                  ; pnow: what the panel shows, from where
:       lda stk,x
        sta pnow,x
        inx
        cpx #PC_N
        bne :-
        ldy #6                  ; (imode .. cmode: how they show)
:       lda imode,y
        sta pnow+PC_N,y
        dey
        bpl :-
        lda err_on
        sta pnow+PC_N+7
        lda errn
        sta pnow+PC_N+8
        lda running
        sta pnow+PC_N+9
        lda pse_t
        sta pnow+PC_N+10
        lda ent                 ; (typing: always)
        bne @draw
        lda pvalid              ; the same as drawn: not again
        beq @draw
        ldx #0
:       lda pnow,x
        cmp pcache,x
        bne @draw
        inx
        cpx #PS_N
        bne :-
        rts
@draw:  ldx #0
:       lda pnow,x
        sta pcache,x
        inx
        cpx #PS_N
        bne :-
        lda #1
        sta pvalid
        lda #0
        sta si
@r:     ldx si
        lda pv_row,x
        tax
        ldy #ED_PX
        jsr at
        ldy #ED_PW-1
:       lda #CH_BLOCK
        sta (dp),y
        lda c_paper
        sta (ep),y
        dey
        bpl :-
        lda c_paper
        sta pcol
        lda si                  ; X: as draw_stack has it
        bne @v
        lda err_on
        beq :+
        jsr fmt_err
        jmp @p
:       lda running
        beq :+
        lda pse_t
        bne :+
        jsr fmt_run
        jmp @p
:       lda ent
        beq @v
        jsr fmt_entry
        jmp @p
@v:     ldx si
        lda pv_off,x
        jsr fmt_slot
@p:     ldy #0                  ; more than 13: an ellipsis, the last 12
        lda olen
        cmp #ED_PW+1
        bcc :+
        sbc #ED_PW-1
        tay
        lda #G_ELL
        jsr putch
        lda #ED_PW-1
:       eor #$FF                ; cx = 13 - the characters
        sec
        adc #ED_PW
        sta cx
:       cpy olen
        beq :+
        lda obuf,y
        jsr putch
        iny
        bne :-
:       inc si
        lda si
        cmp #NPV
        beq :+
        jmp @r
:
        rts
pv_row: .byte 3, 5, 7, 9, 11, 13
pv_off: .byte 0, SLOT, 2*SLOT, 3*SLOT, 4*SLOT, 5*SLOT+REG_I*SLOT
NPV = * - pv_off
pl_row: .byte 2, 4, 6, 8, 10, 12, 14, 15, 16, 17, 18, 19, 20, 21
NPL = * - pl_row
pl_lo:  .lobytes txt_px, txt_py, txt_pz, txt_pt, txt_lastx, txt_pi
        .lobytes txt_k1, txt_k2, txt_k3, txt_k4, txt_k5, txt_k6, txt_k7, txt_k8
pl_hi:  .hibytes txt_px, txt_py, txt_pz, txt_pt, txt_lastx, txt_pi
        .hibytes txt_k1, txt_k2, txt_k3, txt_k4, txt_k5, txt_k6, txt_k7, txt_k8
ed_pk:  .byte ':', KEY_CBM_G, KEY_CBM_M, KEY_CBM_X, KEY_CBM_C, KEY_CBM_V, KEY_CBM_Z, KEY_DEL

; ed_max: emax = the highest top (plen + 1 - ED_N, or 0)
ed_max: lda plen
        sec
        sbc #ED_N-1
        sta emax
        lda plen+1
        sbc #0
        sta emax+1
        bcs :+
        lda #0
        sta emax
        sta emax+1
:       rts

; ed_list: the listing: 20 steps from etop (moved to show pc, unless the
; listing was scrolled since the last key), pc lit, the block, the labels
ed_list:
        jsr ed_max
        lda escr
        bne @clamp
        lda pc                  ; pc above the top: the top
        cmp etop
        lda pc+1
        sbc etop+1
        bcs :+
        lda pc
        sta etop
        lda pc+1
        sta etop+1
        jmp @clamp
:       lda pc                  ; pc below the last row: the top under it
        sec
        sbc etop
        tax
        lda pc+1
        sbc etop+1
        bne @below
        cpx #ED_N
        bcc @clamp
@below: lda pc
        sec
        sbc #ED_N-1
        sta etop
        lda pc+1
        sbc #0
        sta etop+1
@clamp: lda emax
        cmp etop
        lda emax+1
        sbc etop+1
        bcs :+
        lda emax
        sta etop
        lda emax+1
        sta etop+1
:       jsr lbl_tab             ; where the labels are (GTO's targets)
        jsr ed_blk              ; (eblo, ebhi: emark 0 shows none)
        lda #0
        sta si
@row:   lda etop
        clc
        adc si
        sta estep
        lda etop+1
        adc #0
        sta estep+1
        lda si
        clc
        adc #ED_ROW
        sta krow
        jsr ed_paper
        sta pcol
        ldx krow
        ldy #0
        jsr at
        ldy #ED_SB-1
:       lda #CH_BLOCK
        sta (dp),y
        lda pcol
        sta (ep),y
        dey
        bpl :-
        lda plen                ; past the end: empty
        cmp estep
        lda plen+1
        sbc estep+1
        bcs :+
        jmp @next
:
        ldx krow
        ldy #1
        jsr at
        lda estep
        sta tt
        lda estep+1
        sta tt+1
        lda #5
        sta ps_code
        lda #12
        sta ps_name
        lda #1
        sta ps_out
        jsr pr_step
        lda estep
        ora estep+1
        beq @next
        lda pact                ; GTO n, GSB n: where it goes
        cmp #A_GTO
        beq :+
        cmp #A_GSB
        bne @next
:       lda parg2
        cmp #16
        bcs @next               ; (I: known when it runs)
        sta s_arg
        lda #20
        sta cx
        lda #G_TO
        jsr putch
        ldx s_arg               ; one LBL n: it; more: looked for as it runs
        lda lt_hi,x
        bmi @q
        sta tt+1
        lda lt_lo,x
        sta tt
        lda lt_n,x
        cmp #2
        bcc @t
        lda #A_LBL
        sta s_act
        lda #0
        sta s_wild
        ldx estep
        ldy estep+1
        jsr st_srch
        bcs @q
@t:     jsr p3z
        jmp @next
@q:     lda #'?'
        jsr putch
@next:  inc si
        lda si
        cmp #ED_N
        beq :+
        jmp @row
:       rts

; lbl_tab: lt_lo/lt_hi = the step of LBL n's first (lt_hi $FF: none),
; lt_n how many (0, 1, 2: more)
lbl_tab:
        ldx #15
:       lda #$FF
        sta lt_hi,x
        lda #0
        sta lt_n,x
        dex
        bpl :-
        lda #<prog
        sta zp
        lda #>prog
        sta zp+1
        lda #0
        sta tt
        sta tt+1
@n:     lda tt                  ; tt: the step's number - 1
        cmp plen
        lda tt+1
        sbc plen+1
        bcs @r
        ldy #0
        lda (zp),y
        cmp #A_LBL
        bne @x
        iny
        lda (zp),y
        and #15
        tax
        lda lt_n,x
        bne :+
        lda tt                  ; the first: its number
        clc
        adc #1
        sta lt_lo,x
        lda tt+1
        adc #0
        sta lt_hi,x
        lda #1
        sta lt_n,x
        bne @x
:       lda #2
        sta lt_n,x
@x:     lda zp
        clc
        adc #2
        sta zp
        bcc :+
        inc zp+1
:       inc tt
        bne @n
        inc tt+1
        bne @n
@r:     rts

; ed_paper: the paper of step estep's row: pc lit, the block, a label
ed_paper:
        lda plen
        cmp estep
        lda plen+1
        sbc estep+1
        bcc @pap
        lda estep
        cmp pc
        bne :+
        lda estep+1
        cmp pc+1
        bne :+
        lda c_sel
        rts
:       lda emark
        beq @lbl
        lda estep               ; eblo <= estep <= ebhi
        cmp eblo
        lda estep+1
        sbc eblo+1
        bcc @lbl
        lda ebhi
        cmp estep
        lda ebhi+1
        sbc estep+1
        bcc @lbl
        lda c_edit
        rts
@lbl:   lda estep
        ora estep+1
        beq @pap
        lda estep
        sec
        sbc #1
        sta tt
        lda estep+1
        sbc #0
        sta tt+1
        jsr sp_tt
        ldy #0
        lda (zp),y
        cmp #A_LBL
        bne @pap
        lda c_on
        rts
@pap:   lda c_paper
        rts

; ed_sbar: the scroll bar (column 25) when the listing is longer than its
; rows: the arrows, the track, the thumb (its size the share shown)
ed_sbar:
        lda #0
        sta sb_on
        lda emax
        ora emax+1
        bne :+
        ldx #ED_ROW             ; none: paper
        ldy #ED_SB
@clr:   stx krow
        jsr at
        lda c_paper
        sta pcol
        lda #CH_BLOCK
        jsr putc
        ldx krow
        inx
        cpx #ED_ROW+ED_N
        bne @clr
        rts
:       inc sb_on
        lda plen                ; the thumb: 18 * 20 / (plen + 1)
        clc
        adc #1
        sta dv_d
        lda plen+1
        adc #0
        sta dv_d+1
        lda #<(ED_TRK*ED_N)
        sta dv_n
        lda #>(ED_TRK*ED_N)
        sta dv_n+1
        jsr div16
        lda dv_n
        bne :+
        lda #1
:       sta sb_sz
        lda #ED_TRK             ; its place: etop * (18 - size) / emax
        sec
        sbc sb_sz
        tax
        lda #0
        sta dv_n
        sta dv_n+1
        cpx #0
        beq @div
:       lda dv_n
        clc
        adc etop
        sta dv_n
        lda dv_n+1
        adc etop+1
        sta dv_n+1
        dex
        bne :-
@div:   lda emax
        sta dv_d
        lda emax+1
        sta dv_d+1
        jsr div16
        lda dv_n
        clc
        adc #ED_ROW+1
        sta sb_t0
        adc sb_sz
        sta sb_t1
        ldx #ED_ROW
@r:     stx krow
        ldy #ED_SB
        jsr at
        lda c_btn
        sta pcol
        ldx krow
        lda #CH_UP
        cpx #ED_ROW
        beq @p
        lda #CH_DOWN
        cpx #ED_ROW+ED_N-1
        beq @p
        lda #CH_SB_TRACK
        cpx sb_t0
        bcc @p
        cpx sb_t1
        bcs @p
        lda #CH_SB_THUMB
@p:     jsr putc
        ldx krow
        inx
        cpx #ED_ROW+ED_N
        bne @r
        rts

; div16: dv_n = dv_n / dv_d (16 bits; dv_d not 0)
div16:  lda #0
        sta dv_r
        sta dv_r+1
        ldx #16
:       asl dv_n
        rol dv_n+1
        rol dv_r
        rol dv_r+1
        lda dv_r
        sec
        sbc dv_d
        tay
        lda dv_r+1
        sbc dv_d+1
        bcc :+
        sta dv_r+1
        sty dv_r
        inc dv_n
:       dex
        bne :--
        rts

; ed_status: the status line in the editor
ed_status:
        lda emark
        beq :+
        jsr ed_blk
        bcs :+
        lda #<txt_eblk
        ldy #>txt_eblk
        jsr pr
        lda eblo
        sta tt
        lda eblo+1
        sta tt+1
        jsr p3z
        lda #'-'
        jsr putch
        lda ebhi
        sta tt
        lda ebhi+1
        sta tt+1
        jsr p3z
        lda #<txt_eblk2
        ldy #>txt_eblk2
        jmp pr
:       lda #<txt_eedit
        ldy #>txt_eedit
        jsr pr
        jsr free_tt
        jsr p3
        lda #<txt_efree
        ldy #>txt_efree
        jmp pr

; ---------------------------------------------------------------------------
; The mouse in the editor

; ed_click: a click (row mc_row 1-24, mc_col): a step chosen, the scroll
; bar, a key of the panel
ed_click:
        lda mc_row
        sec
        sbc #ED_ROW
        bcc @r
        cmp #ED_N
        bcs @r
        sta tc
        lda mc_col
        cmp #ED_SB
        bcc @step
        beq @bar
        cmp #ED_PX
        bcc @r
        lda mc_row
        sec
        sbc #ED_PK
        bcc @r
        tax
        lda ed_pk,x
        jmp key_char
@step:  lda etop                ; the step there
        clc
        adc tc
        sta tt
        lda etop+1
        adc #0
        sta tt+1
        lda plen
        cmp tt
        lda plen+1
        sbc tt+1
        bcc @r
        lda tt
        sta pc
        lda tt+1
        sta pc+1
        lda #0
        sta escr
@r:     rts
@bar:   lda sb_on
        beq @r
        lda mc_row
        ldx #<-1
        cmp #ED_ROW
        beq @mv
        ldx #1
        cmp #ED_ROW+ED_N-1
        beq @mv
        ldx #<-(ED_N-1)
        cmp sb_t0
        bcc @mv
        ldx #ED_N-1
        cmp sb_t1
        bcs @mv
        rts
@mv:    txa
; ed_scroll: the listing's top moved by A (signed), kept in 0..emax
ed_scroll:
        ldx edit
        beq @r
        sta tc
        ldx #0
        cmp #$80
        bcc :+
        dex
:       clc
        adc etop
        sta etop
        txa
        adc etop+1
        sta etop+1
        bpl :+
        lda #0
        sta etop
        sta etop+1
:       jsr ed_max
        lda emax
        cmp etop
        lda emax+1
        sbc etop+1
        bcs :+
        lda emax
        sta etop
        lda emax+1
        sta etop+1
:       lda #1
        sta escr
        jsr ed_list
        jmp ed_sbar
@r:     rts

; ed_wheel: the wheel turned (wheel: the lines)
ed_wheel:
        lda wheel
        jmp ed_scroll

; ---------------------------------------------------------------------------
        .segment "RODATA"
; the symbols' spellings, typed: the symbol, the letters, 0 (the empty
; one last: x<>y typed XY as well)
gx_tab: .byte G_SQRT, "SQRT", 0, G_SQ, "^2", 0, G_SUPX, "^X", 0
        .byte G_INV, "^-1", 0, G_INV, "-1", 0, G_SWAP, "<>", 0, G_SWAP, 0
        .byte G_DOWN, "DN", 0, G_UP, "UP", 0, G_LE, "<=", 0
        .byte G_NE, "#", 0, G_NE, "!=", 0, G_NE, "<>", 0, G_SIGMA, "S", 0
        .byte G_DELTA, "D", 0, G_PI, "PI", 0, G_XBAR, "MEAN", 0, G_XBAR, "XBAR", 0
        .byte 0
; whole names for some: the action, the name, 0
al_tab: .byte A_SQRT, "SQRT", 0, A_INV, "1/X", 0, A_INV, "INV", 0
        .byte A_SQ, "SQ", 0, A_POW, "POW", 0, A_EXP, "EXP", 0, A_ALOG, "ALOG", 0
        .byte A_ENTER, "ENTER", 0, A_LSTX, "LSTX", 0, A_LSTX, "LASTX", 0
        .byte A_RDN, "RDN", 0
        .byte 0
txt_px:     .byte "X", 0
txt_py:     .byte "Y", 0
txt_pz:     .byte "Z", 0
txt_pt:     .byte "T", 0
txt_pi:     .byte "I", 0
txt_k1:     .byte "{: STEP NAME", 0
txt_k2:     .byte "C={G GO TO", 0
txt_k3:     .byte "C={M MARK", 0
txt_k4:     .byte "C={X CUT", 0
txt_k5:     .byte "C={C COPY", 0
txt_k6:     .byte "C={V PASTE", 0
txt_k7:     .byte "C={Z UNDO", 0
txt_k8:     .byte "{D{E{L STEP OUT", 0
txt_ehelp1: .byte " {F{5 CALC {F{6 KEYPAD {F{2 RUN {F{4 STEP", 0
txt_ehelp2: .byte " C={S SAVE C={L LOAD C={D DARK C={Q QUIT", 0
txt_tstep:  .byte "STEP: ", 0
txt_tgo:    .byte "GO TO: ", 0
txt_tbad:   .byte "NOT A STEP: ", 0
txt_tbad2:  .byte "NOT A STEP", 0
txt_nolbl:  .byte "NO SUCH LABEL", 0
txt_nostep: .byte "NO SUCH STEP", 0
txt_nofind: .byte "NOT FOUND", 0
txt_copied: .byte "COPIED", 0
txt_cut:    .byte "CUT", 0
txt_pasted: .byte "PUT IN", 0
txt_undone: .byte "UNDONE (C= Z AGAIN: REDO)", 0
txt_noundo: .byte "NOTHING TO UNDO", 0
txt_eedit:  .byte "EDIT: ", 0
txt_efree:  .byte " STEPS FREE", 0
txt_eblk:   .byte "BLOCK ", 0
txt_eblk2:  .byte ": C= X C= C DEL", 0

        .segment "BSS"
edit:   .res 1                  ; the editor shown (PRGM mode)
etop:   .res 2                  ; the listing's first step
emax:   .res 2                  ;  its highest
escr:   .res 1                  ; scrolled (wheel, bar): pc may be off it
estep:  .res 2
emark:  .res 1                  ; a block marked: from emk
emk:    .res 2
eblo:    .res 2                  ; the block
ebhi:    .res 2
bn16:   .res 2
sb_on:  .res 1                  ; the scroll bar: shown, the thumb's rows
sb_sz:  .res 1
sb_t0:  .res 1
sb_t1:  .res 1
dv_n:   .res 2
dv_d:   .res 2
dv_r:   .res 2
ps_code: .res 1                 ; pr_step: the key code's column, the name's,
ps_name: .res 1                 ;  a label's name that much to the left
ps_out: .res 1
tbuf:   .res TMAX+1             ; a step's name typed
tlen:   .res 1
tpos:   .res 1
ebad:   .res 1
pa:     .res 1                  ; ed_parse
pp:     .res 1
pnx:    .res 1
pg:     .res 1
pk:     .res 1
pfind:  .res 1
pwild:  .res 1
s_act:  .res 1                  ; st_srch
s_arg:  .res 1
s_wild: .res 1
ex_sw:  .res 1
quick:  .res 1                  ; show: only the status line (a prompt typed)
pvalid: .res 1                  ; the panel as pcache
pcache: .res PS_N
pnow:   .res PS_N
lt_lo:  .res 16                 ; lbl_tab
lt_hi:  .res 16
lt_n:   .res 16
usoff:  .res 1
uvalid: .res 1
clen:   .res 2                  ; the clipboard: its steps
eclip:   .res MAXSTEP*2
ubuf:   .res UB_LEN             ; undo: plen, pc, the steps before the edit
        .segment "HICODE"
