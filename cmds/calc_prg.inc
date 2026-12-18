; ===========================================================================
; calc_prg.inc - CALC's programs (step 4) and its files, NAME.CAL (calc.s)
;
; A program: up to MAXSTEP steps of 2 bytes (prog): the action and its
; argument (calc_tab.inc), step n at prog + (n-1)*2; step 0 is the top
; and does nothing. pc is the step shown in PRGM mode (a key goes in
; after it) and, running, the step done next. P/R (F5) switches PRGM
; mode; SST BST step; GTO GSB RTN R/S PSE; the tests, DSZ ISZ (I),
; DSE ISG (I as nnnnn.xxxyy), F? and B? do the next step only when true
; (running); from the keys they say TRUE or FALSE. NRET subroutine levels.
;
; NAME.CAL: a PRG file: its load address (st_begin), then the state from
; st_begin (calc.s: "CAL1", the modes, the flags, the stack, the
; registers, plen, pc) and the plen steps; docs/CALC.md. Saved with C= S,
; loaded with C= L (or C= O), or named on the command line.
; ===========================================================================

RUN_BATCH  = 8                  ; steps between looks at the keyboard
PSE_FRAMES = 50                 ; PSE: a second (PAL)
ST_HDR = prog - st_begin        ; the state before the steps
LB = lbuf + 2 - st_begin        ; (a field of the state in lbuf: field+LB)

; ---------------------------------------------------------------------------
; Program memory

; sp_tt: zp = prog + tt*2, the place of step tt+1
sp_tt:  lda tt
        asl a
        sta zp
        lda tt+1
        rol a
        sta zp+1
        lda zp
        clc
        adc #<prog
        sta zp
        lda zp+1
        adc #>prog
        sta zp+1
        rts

; mv_n: mvn = (plen - pc) * 2, the bytes after step pc
mv_n:   lda plen
        sec
        sbc pc
        sta mvn
        lda plen+1
        sbc pc+1
        sta mvn+1
        asl mvn
        rol mvn+1
        rts

dec_mvn:
        lda mvn
        bne :+
        dec mvn+1
:       dec mvn
        rts

; prg_insert: the step act, arg put in after step pc (PRGM mode); pc on
; it. Full: ERROR 4
prg_insert:
        lda plen
        cmp #<MAXSTEP
        bne :+
        lda plen+1
        cmp #>MAXSTEP
        bne :+
        ldx #4
        jmp calc_err
:       jsr ed_snap             ; (undo: calc_ed.inc)
        lda plen                ; zp = the end; the steps after pc up 2
        sta tt
        lda plen+1
        sta tt+1
        jsr sp_tt
        jsr mv_n
@mv:    lda mvn
        ora mvn+1
        beq @put
        lda zp
        bne :+
        dec zp+1
:       dec zp
        ldy #0
        lda (zp),y
        ldy #2
        sta (zp),y
        jsr dec_mvn
        jmp @mv
@put:   ldy #0                  ; (zp: step pc+1's place)
        lda act
        sta (zp),y
        iny
        lda arg
        sta (zp),y
        inc plen
        bne :+
        inc plen+1
:       inc pc
        bne :+
        inc pc+1
:       rts

; prg_delete: step pc taken out (the back arrow in PRGM mode); pc on the
; one before
prg_delete:
        lda pc
        ora pc+1
        beq @r
        jsr ed_snap             ; (undo: calc_ed.inc)
        jsr pc_less
        lda tt                  ; zp = step pc's place
        sta pc
        lda tt+1
        sta pc+1
        jsr sp_tt
        jsr mv_n
        lda mvn                 ; (plen - pc + 1 steps: the one after too)
        sec
        sbc #2
        sta mvn
        bcs @mv
        dec mvn+1
@mv:    lda mvn
        ora mvn+1
        beq @e
        ldy #2
        lda (zp),y
        ldy #0
        sta (zp),y
        inc zp
        bne :+
        inc zp+1
:       jsr dec_mvn
        jmp @mv
@e:     lda plen
        bne :+
        dec plen+1
:       dec plen
@r:     rts

; pc_less: tt = pc - 1
pc_less:
        lda pc
        sec
        sbc #1
        sta tt
        lda pc+1
        sbc #0
        sta tt+1
        rts

; ---------------------------------------------------------------------------
; Running

; run_steps: a few steps (the main loop, between looks at the keys); a
; PSE: a frame of it
run_steps:
        lda pse_t
        beq @go
        lda frame
:       cmp frame
        beq :-
        dec pse_t
        bne @r
        jmp show                ; (RUNNING again)
@go:    lda #RUN_BATCH
        sta rb
@n:     jsr step1
        lda running
        beq @r
        lda pse_t
        beq :+
        jmp show                ; (X shown while it pauses)
:       dec rb
        bne @n
@r:     rts

; step1: the step pc done, pc on the next first. Step 0: nothing; past
; the last step: as RTN
step1:  lda pc
        ora pc+1
        bne :+
        inc pc
        rts
:       lda plen
        cmp pc
        lda plen+1
        sbc pc+1
        bcs :+
        jsr end_entry
        jmp a_rtn
:       jsr pc_less
        jsr sp_tt
        ldy #0
        lda (zp),y
        sta act
        iny
        lda (zp),y
        sta arg
        inc pc
        bne :+
        inc pc+1
:       ldx act
        lda act_fl,x
        sta afl
        and #AF_ENTRY           ; (a digit: the number goes on)
        bne :+
        jsr end_entry
:       jmp exec

; prg_stop: a key pressed while it runs
prg_stop:
        lda #0
        sta running
        sta pse_t
        jmp end_entry

; skip_z: running, Z set: the next step left out
skip_z: php
        lda running
        beq @r
        plp
        bne :+
        inc pc
        bne :+
        inc pc+1
:       rts
@r:     plp
        rts

; cond: Z clear: true. Running: false leaves the next step out; from the
; keys: TRUE or FALSE
cond:   php
        lda running
        beq :+
        plp
        jmp skip_z
:       lda #<txt_true
        ldy #>txt_true
        plp
        bne :+
        lda #<txt_false
        ldy #>txt_false
:       jmp msg

; ---------------------------------------------------------------------------
; The program keys

a_lbl:  rts                     ; (a mark)

; a_pr: P/R (F5), PRGM mode on and off
a_pr:   lda prgm
        eor #1
        sta prgm
        lda #0
        sta pend
        sta emark
        lda edit                ; the editor shown: the keypad back
        beq :+
        lda #0
        sta edit
        jmp draw_screen
:       rts

; a_sst: PRGM mode: the next step shown; else the step done (and the
; next shown)
a_sst:  lda prgm
        beq @run
        inc pc
        bne :+
        inc pc+1
:       lda plen
        cmp pc
        lda plen+1
        sbc pc+1
        bcs @r
        lda #0
        sta pc
        sta pc+1
@r:     rts
@run:   lda #1
        sta running
        jsr step1
        lda #0
        sta running
        sta pse_t
        rts

; a_bst: the step before (from 0: the last)
a_bst:  lda pc
        ora pc+1
        bne :+
        lda plen
        sta pc
        lda plen+1
        sta pc+1
        rts
:       jsr pc_less
        lda tt
        sta pc
        lda tt+1
        sta pc+1
        rts

; a_clp: CLEAR PRGM: in PRGM mode the program cleared; both: to step 0
a_clp:  lda prgm
        beq :+
        jsr ed_snap             ; (undo: calc_ed.inc)
        lda #0
        sta plen
        sta plen+1
:       lda #0
        sta pc
        sta pc+1
        sta rsp
        rts

; a_rs: R/S: running, it stops; from the keys it runs from pc
a_rs:   lda running
        eor #1
        sta running
        rts

; a_gto: GTO n: to the label (from the keys: the subroutines forgotten)
a_gto:  jsr find_lbl
        jsr pc_tt
        lda running
        bne :+
        sta rsp
:       rts

pc_tt:  lda tt
        sta pc
        lda tt+1
        sta pc+1
        rts

; prg_goto_step: GTO . nnn (from the keys, not recorded): to step gstep
prg_goto_step:
        lda plen
        cmp gstep
        lda plen+1
        sbc gstep+1
        bcs :+
        ldx #4
        jmp calc_err
:       lda gstep
        sta pc
        lda gstep+1
        sta pc+1
        lda #0
        sta rsp
        rts

; a_gsb: GSB n: running, the subroutine (the step after kept, NRET
; deep: ERROR 5); from the keys it runs from the label
a_gsb:  jsr find_lbl
        lda running
        bne @sub
        sta rsp
        jsr pc_tt
        lda #1
        sta running
        rts
@sub:   ldx rsp
        cpx #NRET*2
        bcc :+
        ldx #5
        jmp calc_err
:       lda pc
        sta rstk,x
        lda pc+1
        sta rstk+1,x
        inx
        inx
        stx rsp
        jmp pc_tt

; a_rtn: RTN: back after the GSB; none: it stops, at step 0
a_rtn:  lda running
        beq @top
        ldx rsp
        beq @stop
        dex
        dex
        stx rsp
        lda rstk,x
        sta pc
        lda rstk+1,x
        sta pc+1
        rts
@stop:  lda #0
        sta running
@top:   lda #0
        sta pc
        sta pc+1
        sta rsp
        rts

; find_lbl: tt = the step of LBL arg (0-15; 16: I's value), looked for
; from pc on, round from the top; none: ERROR 4
find_lbl:
        lda arg
        cmp #16
        bcc :+
        jsr i_small
        cmp #16
        bcs @bad
:       sta s_arg               ; (st_srch: calc_ed.inc)
        lda #A_LBL
        sta s_act
        lda #0
        sta s_wild
        ldx pc
        ldy pc+1
        jsr st_srch
        bcs @bad
        rts
@bad:   ldx #4
        jmp calc_err

; a_pse: PSE: running, X shown for a second
a_pse:  lda running
        beq :+
        lda #PSE_FRAMES
        sta pse_t
:       rts

; a_sf a_cf a_fq: SF n, CF n, F? n (flags 0-9; 4 C, 5 G)
a_sf:   ldx arg
        jsr flag_bit
        ora flags,y
        sta flags,y
        rts
a_cf:   ldx arg
        jsr flag_bit
        eor #$FF
        and flags,y
        sta flags,y
        rts
a_fq:   ldx arg
        jsr flag_bit
        and flags,y
        jmp cond

; a_xi: x<>I
a_xi:   ldx #SLOT-1
:       lda SX,x
        ldy regs+REG_I*SLOT,x
        sta regs+REG_I*SLOT,x
        tya
        sta SX,x
        dex
        bpl :-
        jmp lift_on

; a_test: x<=y x<0 x>y x>0 x#y x#0 x=y x=0 (in their order: the odd
; ones with 0)
a_test: lda act
        sec
        sbc #A_XLEY
        sta tst_i
        lda imode
        bne @int
        fld SX
        lda tst_i
        lsr a
        bcs @z
        fcmp SY
        jmp @r
@z:     fcmp c_0
        jmp @r
@int:   jsr i_cmp
@r:     clc                     ; ($FF less, 0 equal, 1 greater) + 1
        adc #1
        tax
        lda bits,x
        ldx tst_i
        and tst_mask,x
        jmp cond
tst_mask: .byte 3, 1, 4, 4, 5, 5, 2, 2

; i_cmp: X with Y (tst_i even) or 0 in the mode: A $FF less, 0 equal,
; 1 greater
i_cmp:  lda #0
        jsr ld_ia
        jsr ikey
        ldx #7
:       lda ia,x
        sta itq,x
        dex
        bpl :-
        lda tst_i
        lsr a
        bcs @z
        lda #SLOT
        jsr ld_ia
        jmp @k
@z:     jsr zero8
@k:     jsr ikey
        ldx #7
:       lda itq,x
        cmp ia,x
        bne @ne
        dex
        bpl :-
        lda #0
        rts
@ne:    bcc :+
        lda #1
        rts
:       lda #$FF
        rts

; ikey: ia made a key that compares as an unsigned number: signed modes
; the sign extended (1's: a negative one + 1), the top bit turned over
ikey:   lda cmode
        cmp #CM_UNS
        beq @r
        jsr sign_a
        beq @f
        ldx #7
:       lda wmask,x
        eor #$FF
        ora ia,x
        sta ia,x
        dex
        bpl :-
        lda cmode
        cmp #CM_1S
        bne @f
        jsr inc_a
@f:     lda ia+7
        eor #$80
        sta ia+7
@r:     rts

; a_dsz a_isz: I - 1, I + 1; 0: the next step left out
a_dsz:  lda #$FF
        .byte $2C
a_isz:  lda #1
        sta idir
        lda imode
        bne @int
        fld FONE
        lda idir
        bmi :+
        fadd regs+REG_I*SLOT    ; I + 1
        jmp @st
:       fsub regs+REG_I*SLOT    ; I - 1
@st:    fst regs+REG_I*SLOT
        lda FACEXP
        jmp skip_z
@int:   ldx #7
:       lda regs+REG_I*SLOT,x
        sta ia,x
        dex
        bpl :-
        lda idir
        bmi :+
        jsr inc_a
        jmp @m
:       jsr dec_a
@m:     jsr mask_a
        ldx #7
:       lda ia,x
        sta regs+REG_I*SLOT,x
        dex
        bpl :-
        jsr zero_a
        jmp skip_z

dec_a:  ldx #0
:       lda ia,x
        dec ia,x
        cmp #0
        bne :+
        inx
        cpx #8
        bne :-
:       rts

; a_isg a_dse (FLOAT): I is nnnnn.xxxyy: n + yy, skip when over xxx;
; n - yy, skip when xxx or under (yy 0: 1)
a_isg:  lda #1
        .byte $2C
a_dse:  lda #$FF
        sta idir
        need_float
        fld regs+REG_I*SLOT
        lda FACSGN
        sta lsgn
        jsr ABS
        fst tf1                 ; |I|
        jsr INT
        fst tf2                 ; |n|
        fsub tf1                ; the fraction
        fmul c_1e5
        fadd c_half
        jsr INT
        fst tf3                 ; xxxyy
        fld c_100
        fdiv tf3
        jsr INT
        fst tf4                 ; xxx
        fmul c_100
        fsub tf3                ; yy
        lda FACEXP
        bne :+
        fld FONE
:       fst tf5
        fld tf2                 ; n
        lda lsgn
        bpl :+
        jsr NEGOP
:       lda idir
        bmi :+
        fadd tf5                ; n + yy
        jmp @n
:       fst tf6
        fld tf5
        fsub tf6                ; n - yy
@n:     fst tf6
        lda FACSGN              ; I = n and the fraction, n's sign
        sta lsgn
        jsr ABS
        fst tf7
        fld c_1e5
        fdiv tf3
        fadd tf7
        lda lsgn
        bpl :+
        jsr NEGOP
:       fst regs+REG_I*SLOT
        fld tf6
        fcmp tf4                ; n with xxx
        ldx idir
        bmi :+
        cmp #1                  ; ISG: over: skip
        jmp skip_z
:       cmp #1                  ; DSE: not over: skip
        beq :+
        lda #0
        jmp skip_z
:       lda #1
        jmp skip_z

; ---------------------------------------------------------------------------
; PRGM mode on the screen: 6 steps (rows 2-7), step pc lit (the third)

draw_prog:
        lda #6                  ; pr_step's columns
        sta ps_code
        lda #17
        sta ps_name
        lda #0
        sta ps_out
        sta si
@row:   lda si
        clc
        adc #ROW_L
        sta krow
        tax
        jsr clear_row
        lda pc                  ; tt = pc - 2 + si
        sec
        sbc #2
        sta tt
        lda pc+1
        sbc #0
        sta tt+1
        lda tt
        clc
        adc si
        sta tt
        lda tt+1
        adc #0
        sta tt+1
        bmi @next
        lda plen
        cmp tt
        lda plen+1
        sbc tt+1
        bcc @next
        lda c_paper
        ldx si
        cpx #2
        bne @p
        ldx krow                ; the step pc: its row lit
        ldy #0
        jsr at
        ldy #39
        lda c_on
:       sta (ep),y
        dey
        bpl :-
@p:     sta pcol
        ldx krow
        ldy #1
        jsr at
        jsr pr_step
@next:  inc si
        lda si
        cmp #6
        bne @row
        rts

; pr_step: step tt: "nnn-", its key code (on this keypad: row, column;
; f 41, g 42 first; a digit itself), its name and argument
pr_step:
        jsr p3z
        lda #'-'
        jsr putch
        lda tt
        ora tt+1
        bne :+
        rts
:       lda tt
        bne :+
        dec tt+1
:       dec tt
        jsr sp_tt
        ldy #0
        lda (zp),y
        sta pact
        iny
        lda (zp),y
        sta parg2
        lda ps_code
        sta cx
        jsr pr_code
        lda ps_name             ; (the editor: a label to the left)
        ldx pact
        cpx #A_LBL
        bne :+
        sbc ps_out
:       sta cx
        lda pact
        jsr aname_ptr
        ldy #0
:       lda (zq),y
        cmp #' '
        beq :+
        jsr putch
        iny
        cpy #4
        bne :-
:       ldx pact
        lda act_fl,x
        and #AF_ARG
        beq @r
        pha
        lda #' '
        jsr putch
        pla
        cmp #AK_REG
        beq @reg
        cmp #AK_DIG
        beq @dig
        lda parg2               ; a label: 0-9 A-F, 16 I
        cmp #16
        bcc @hx
        lda #'I'
        jmp putch
@hx:    tax
        lda hexd,x
        jmp putch
@dig:   lda parg2
        ora #'0'
        jmp putch
@reg:   lda parg2
        lsr a
        lsr a
        lsr a
        lsr a
        lsr a
        beq :+
        tax
        lda ops_c-1,x
        jsr putch
:       lda parg2
        and #$1F
        cmp #REG_I
        bcc @rn
        bne @ii
        lda #'I'
        jmp putch
@ii:    lda #<txt_ind
        ldy #>txt_ind
        jmp pr
@rn:    cmp #10
        bcc :+
        pha
        lda #'.'
        jsr putch
        pla
        sec
        sbc #10
:       ora #'0'
        jmp putch
@r:     rts

; pr_code: the key code of the action pact on this keypad (none: blank)
pr_code:
        lda pact
        cmp #A_D0
        bcc @find
        cmp #A_DF+1
        bcs @find
        sbc #A_D0-1             ; (carry clear)
        tax
        lda cx
        clc
        adc #4
        sta cx
        lda hexd,x
        jmp putch
@find:  ldx #3*NKEYS-1
:       cmp kp_face,x
        beq @f
        dex
        bpl :-
        rts
@f:     ldy #0                  ; Y the layer, X the key
:       cpx #NKEYS
        bcc :+
        txa
        sbc #NKEYS
        tax
        iny
        bne :-
:       tya
        beq @face
        lda #'4'
        jsr putch
        tya
        ora #'0'
        jsr putch
        lda #' '
        jsr putch
        jmp @k
@face:  lda cx
        clc
        adc #3
        sta cx
@k:     txa                     ; row 1-4, column 1-9, 0
        ldy #0
:       cmp #10
        bcc :+
        sbc #10
        iny
        bne :-
:       sta tc
        iny
        tya
        ora #'0'
        jsr putch
        ldx tc
        inx
        cpx #10
        bne :+
        ldx #0
:       txa
        ora #'0'
        jmp putch

; p3z: tt (0-999) in 3 digits; p3: without the leading zeros
p3z:    lda #0
        .byte $2C
p3:     lda #1
        sta lz
        lda tt
        sta d16
        lda tt+1
        sta d16+1
        ldx #0
@h:     lda d16
        sec
        sbc #100
        tay
        lda d16+1
        sbc #0
        bcc :+
        sta d16+1
        sty d16
        inx
        bne @h
:       jsr @dg
        lda d16
        ldx #0
:       cmp #10
        bcc :+
        sbc #10
        inx
        bne :-
:       pha
        jsr @dg
        pla
        ora #'0'
        jmp putch
@dg:    txa                     ; a digit (a leading 0 left out)
        bne :+
        ldy lz
        bne @r
:       ora #'0'
        jsr putch
        lda #0
        sta lz
@r:     rts

; prg_status: PRGM mode's status line: the steps free
prg_status:
        lda edit
        beq :+
        jmp ed_status
:       lda #<txt_prgmmsg
        ldy #>txt_prgmmsg
        jsr pr
        jsr free_tt
        jsr p3
        lda #<txt_free
        ldy #>txt_free
        jmp pr

; ---------------------------------------------------------------------------
; Files: NAME.CAL

; take_args: the command line (SHELL.md, Arguments): CALC ["]NAME["]
; [/Dn] -> nbuf, nlen (0: none); /Dn the drive, adrive (0: none)
take_args:
        lda #0
        sta nlen
        sta adrive
        lda BUF                 ; run from BASIC: none
        bmi @r
        ldy COUNT
:       lda BUF,y               ; spaces
        cmp #' '
        bne :+
        iny
        bne :-
:       ldx #0
        cmp #'"'
        bne @plain
        iny
:       lda BUF,y               ; "NAME"
        beq @got
        cmp #'"'
        beq @got
        jsr @add
        iny
        bne :-
@plain: lda BUF,y               ; NAME up to a space or a comma
        beq @got
        cmp #' '
        beq @got
        cmp #','
        beq @got
        jsr @add
        iny
        bne @plain
@got:   stx nlen
@sl:    lda BUF,y               ; then /Dn: the drive
        beq @r
        iny
        cmp #'/'
        bne @sl
        lda BUF,y
        cmp #'D'
        bne @sl
        iny
        ldx #0
@dig:   lda BUF,y
        sec
        sbc #'0'
        cmp #10
        bcs @dn
        sta tc
        txa                     ; X * 10 + the digit
        asl a
        sta tt
        asl a
        asl a
        clc
        adc tt
        adc tc
        tax
        iny
        bne @dig
@dn:    cpx #8                  ; 8-30
        bcc @r
        cpx #31
        bcs @r
        stx adrive
@r:     rts
@add:   cpx #NAME_MAX
        bcs :+
        sta nbuf,x
        inx
:       rts

; k_save, k_load: C= S, C= L: the name asked for (the last one offered)
k_save: lda #1
        .byte $2C
k_load: lda #2
        sta nmode
        sta nfresh
        lda #0
        sta pend
        sta shift
        jmp end_entry

; name_key: a key while the name is typed: RETURN saves or loads, STOP
; cancels, DEL and the back arrow take a character out
name_key:
        lda nmode               ; a step's name, where to go: the editor's
        cmp #3
        bcc :+
        jmp ed_nkey
:       lda kc
        cmp #KEY_RETURN
        beq @go
        cmp #KEY_STOP
        beq @cancel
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
        cmp #'"'
        beq @r
        cmp #','
        beq @r
        ldx nfresh              ; the first character: a new name
        beq :+
        ldx #0
        stx nlen
        stx nfresh
:       ldx nlen
        cpx #NAME_MAX
        bcs @r
        sta nbuf,x
        inc nlen
        inc quick               ; (show: the status line only)
@r:     rts
@del:   inc quick
        lda #0
        sta nfresh
        lda nlen
        beq @r
        dec nlen
        rts
@cancel:
        lda #0
        sta nmode
        rts
@go:    lda nlen
        beq @cancel
        ldx nmode
        lda #0
        sta nmode
        cpx #1
        beq do_save
        jmp do_load

; name_status: the status line while the name is typed
name_status:
        lda nmode               ; (the editor's: calc_ed.inc)
        cmp #3
        bcc :+
        jmp ed_nstat
:       lda #<txt_saveas
        ldy #>txt_saveas
        ldx nmode
        cpx #1
        beq :+
        lda #<txt_loadfrom
        ldy #>txt_loadfrom
:       jsr pr
        jsr pr_name
        lda #'_'
        jmp putch
pr_name:
        ldy #0
:       cpy nlen
        beq :+
        lda nbuf,y
        jsr putch
        iny
        bne :-
:       rts

; add_ext: a name without a point: .CAL put after it
add_ext:
        ldx nlen
        beq @r
:       lda nbuf-1,x
        cmp #'.'
        beq @r
        dex
        bne :-
        ldx nlen
        cpx #NAME_MAX-3
        bcs @r
        ldy #0
:       lda txt_ext,y
        sta nbuf,x
        inx
        iny
        cpy #4
        bne :-
        stx nlen
@r:     rts

; do_save: the state and the program to NAME.CAL (scratched first)
do_save:
        jsr add_ext
        lda #'S'                ; "S0:NAME"
        sta cmdbuf
        ldx #1
        jsr name_at
        ldx #<cmdbuf
        ldy #>cmdbuf
        jsr SETNAM
        jsr cmd_open
        bcc :+
        rts
:
        jsr read_status
        bcc :+
        jmp file_fail
:
        ldx #0                  ; "0:NAME,P,W"
        jsr name_at
        tax
        ldy #0
:       lda txt_pw,y
        sta cmdbuf,x
        inx
        iny
        cpy #4
        bne :-
        txa
        ldx #<cmdbuf
        ldy #>cmdbuf
        jsr SETNAM
        jsr file_open
        bcc :+
        rts
:
        ldx #LF_FILE
        jsr CHKOUT
        bcc :+
        jmp @kerr
:
        lda #<st_begin          ; the load address
        jsr CHROUT
        lda #>st_begin
        jsr CHROUT
        lda plen                ; to the last step
        sta tt
        lda plen+1
        sta tt+1
        jsr sp_tt
        lda zp
        sta wend
        lda zp+1
        sta wend+1
        lda #<st_begin
        sta zp
        lda #>st_begin
        sta zp+1
@wr:    lda zp
        cmp wend
        lda zp+1
        sbc wend+1
        bcs @end
        ldy #0
        lda (zp),y
        jsr CHROUT
        inc zp
        bne @wr
        inc zp+1
        bne @wr
@end:   jsr close_file
        bcc :+
        rts
:
        lda #<txt_saved
        ldy #>txt_saved
        jmp msg_name
@kerr:  jsr read_status
@bad:   jmp file_fail
@r:     rts

; do_load: NAME.CAL read (into lbuf, checked), the state and program set
do_load:
        jsr add_ext
        lda #0
        jsr SETNAM
        jsr cmd_open
        bcc :+
        rts
:
        ldx #0                  ; "0:NAME"
        jsr name_at
        ldx #<cmdbuf
        ldy #>cmdbuf
        jsr SETNAM
        jsr file_open
        bcc :+
        rts
:
        ldx #LF_FILE
        jsr CHKIN
        bcc :+
        jmp @kerr
:
        ldx #0                  ; lbuf cleared
        txa
:       sta lbuf,x
        sta lbuf+$100,x
        sta lbuf+$200,x
        sta lbuf+$300,x
        sta lbuf+LB_LEN-$100,x
        inx
        bne :-
        lda #<lbuf
        sta zp
        lda #>lbuf
        sta zp+1
@rd:    lda zp                  ; at most LB_LEN
        cmp #<(lbuf+LB_LEN)
        lda zp+1
        sbc #>(lbuf+LB_LEN)
        bcs @full
        jsr CHRIN
        ldy #0
        sta (zp),y
        inc zp
        bne :+
        inc zp+1
:       jsr READST
        beq @rd
        and #$BF                ; anything but the end: an error
        beq :+
        jmp @kerr
:
@full:  jsr close_file
        bcc :+
        rts
:
        jmp @chk
@nt:    jmp @not
@chk:   ldx #3                  ; "CAL1"
:       lda lbuf+2,x
        cmp txt_magic,x
        bne @nt
        dex
        bpl :-
        ldx #6                  ; the modes in range
:       lda imode+LB,x
        cmp st_max,x
        beq :+
        bcs @nt
:       dex
        bpl :--
        lda wsize+LB
        beq @nt
        lda plen+LB             ; plen <= MAXSTEP
        cmp #<(MAXSTEP+1)
        lda plen+LB+1
        sbc #>(MAXSTEP+1)
        bcs @nt
        lda zp                  ; and all of it read
        sec
        sbc #<(lbuf+2+ST_HDR)
        sta tt
        lda zp+1
        sbc #>(lbuf+2+ST_HDR)
        sta tt+1
        bcc @nt
        lsr tt+1
        ror tt
        lda tt
        cmp plen+LB
        lda tt+1
        sbc plen+LB+1
        bcc @nt
        ldx #0                  ; the state from it
:       lda lbuf+2,x
        sta st_begin,x
        lda lbuf+2+$100,x
        sta st_begin+$100,x
        lda lbuf+2+$200,x
        sta st_begin+$200,x
        lda lbuf+2+$300,x
        sta st_begin+$300,x
        lda lbuf+2+ST_LEN-$100,x
        sta st_begin+ST_LEN-$100,x
        inx
        bne :-
        lda plen                ; pc within the program
        cmp pc
        lda plen+1
        sbc pc+1
        bcs :+
        lda #0
        sta pc
        sta pc+1
:       lda edit                ; (the editor stays: PRGM mode)
        sta prgm
        lda #0
        sta ent
        sta emark
        sta uvalid
        sta escr
        sta etop
        sta etop+1
        sta running
        sta rsp
        sta pend
        sta shift
        sta hyp
        lda #$FF
        sta kp_shift
        jsr int_setws
        jsr kp_load
        jsr draw_screen
        lda #<txt_loaded
        ldy #>txt_loaded
        jmp msg_name
@not:   lda #<txt_notcal
        ldy #>txt_notcal
        jmp msg
@kerr:  jsr read_status
        jmp file_fail
@r:     rts
st_max: .byte 1, 2, 2, 9, 3, 64, 2      ; imode angm dmode ddig ibase wsize cmode

; msg_name: the text A/Y and the name on the status line
msg_name:
        sta zq
        sty zq+1
        ldy #0
        ldx #0
:       lda (zq),y
        beq :+
        sta stbuf,x
        inx
        iny
        bne :-
:       ldy #0
:       cpy nlen
        beq :+
        lda nbuf,y
        sta stbuf,x
        inx
        iny
        bne :-
:       lda #0
        sta stbuf,x
        lda #<stbuf
        ldy #>stbuf
        jmp msg

; file_open: the file (SETNAM done) opened on LF_FILE, the drive asked;
; carry set: not (the message set, the channels closed)
file_open:
        lda #LF_FILE
        ldx drive
        ldy #LF_FILE
        jsr SETLFS
        jsr OPEN
        bcs :+
        jsr read_status
        bcs file_fail
        rts
:       jsr read_status
; file_fail: the file and the command channel closed (the message is the
; drive's)
file_fail:
        jsr CLRCHN
        lda #LF_FILE
        jsr CLOSE
        jsr cmd_close
        sec
        rts

; close_file: the file closed, the drive's answer read; carry set when
; it is an error
close_file:
        jsr CLRCHN
        lda #LF_FILE
        jsr CLOSE
        jsr read_status
        php
        jsr cmd_close
        plp
        rts

; name_at: "0:" and the name (nbuf, nlen) into cmdbuf from X (a colon in
; the name, a path: the name alone); A = the length
name_at:
        ldy #0
:       cpy nlen
        beq :+
        lda nbuf,y
        iny
        cmp #':'
        bne :-
        ldy #0
        beq @name
:       lda #'0'
        sta cmdbuf,x
        inx
        lda #':'
        sta cmdbuf,x
        inx
        ldy #0
@name:  cpy nlen
        beq :+
        lda nbuf,y
        sta cmdbuf,x
        inx
        iny
        bne @name
:       txa
        rts

; cmd_open: channel 15 opened (the name set before); carry set: no drive
cmd_open:
        lda #LF_CMD
        ldx drive
        ldy #15
        jsr SETLFS
        jsr OPEN
        bcs nodev
        jsr READST
        bmi nodev
        clc
        rts

cmd_close:
        jsr CLRCHN
        lda #LF_CMD
        jmp CLOSE

; read_status: the drive's answer into stbuf (0 at its end); A its
; number; carry set when it is an error (20 or more: the message is
; the answer; no drive: NO DRIVE)
read_status:
        ldx #LF_CMD
        jsr CHKIN
        bcs nodev
        ldy #0
@rd:    sty st_y
        jsr CHRIN
        ldy st_y
        cmp #$0D
        beq @end
        cpy #38
        bcs :+
        sta stbuf,y
        iny
:       sty st_y
        jsr READST
        ldy st_y
        and #$80
        bne nodev
        jsr READST
        ldy st_y
        and #$40
        beq @rd
@end:   lda #0
        sta stbuf,y
        jsr CLRCHN
        lda stbuf               ; "nn,..." -> nn
        and #$0F
        asl a
        sta st_y
        asl a
        asl a
        adc st_y
        sta st_y
        lda stbuf+1
        and #$0F
        adc st_y
        cmp #20
        bcc :+
        pha
        lda #<stbuf
        ldy #>stbuf
        jsr msg
        pla
        sec
:       rts
nodev:  jsr cmd_close
        lda #<txt_nodrive
        ldy #>txt_nodrive
        jsr msg
        lda #99
        sec
        rts

; k_new: C= + N: everything as new
k_new:  jsr calc_reset
        lda #0
        sta prgm
        sta edit
        sta emark
        sta uvalid
        sta running
        sta rsp
        jmp draw_screen

        .segment "RODATA"
txt_ind:      .byte "(i)", 0
txt_prgmmsg:  .byte "PRGM: ", 0
txt_free:     .byte " FREE, F6 EDITOR, F5 ENDS", 0
txt_saveas:   .byte "SAVE AS: ", 0
txt_loadfrom: .byte "LOAD: ", 0
txt_saved:    .byte "SAVED ", 0
txt_loaded:   .byte "LOADED ", 0
txt_notcal:   .byte "NOT A .CAL FILE", 0
txt_nodrive:  .byte "NO DRIVE", 0
txt_ext:      .byte ".CAL"
txt_pw:       .byte ",P,W"

        .segment "BSS"
nbuf:   .res NAME_MAX           ; the file's name
nlen:   .res 1
adrive: .res 1
nmode:  .res 1                  ; the name asked for: 1 to save, 2 to load
nfresh: .res 1                  ; the name offered (a key replaces it)
cmdbuf: .res NAME_MAX + 8
stbuf:  .res 40                 ; the drive's answer, a message
st_y:   .res 1
wend:   .res 2
rstk:   .res NRET*2             ; the subroutines' returns
rsp:    .res 1
pse_t:  .res 1                  ; PSE's frames
rb:     .res 1
mvn:    .res 2
lbl_n:  .res 1
tst_i:  .res 1
idir:   .res 1
lsgn:   .res 1
pact:   .res 1
parg2:  .res 1
lz:     .res 1
d16:    .res 2
        .segment "HICODE"
