; ===========================================================================
; calc_fp.inc - CALC's numbers (calc.s): the stack, typing a number, the
; display (FIX SCI ENG), the registers, the scientific functions. In
; BASIC's floating point: a number is 5 bytes (MFLPT) in an 8-byte slot
; ===========================================================================

; FAC from / to memory, the operations with memory (BASIC's)
.macro fld addr
        lda #<(addr)
        ldy #>(addr)
        jsr MOVFM
.endmacro
.macro fst addr
        ldx #<(addr)
        ldy #>(addr)
        jsr MOVMF
.endmacro
.macro fadd addr                ; FAC = mem + FAC
        lda #<(addr)
        ldy #>(addr)
        jsr FADD
.endmacro
.macro fsub addr                ; FAC = mem - FAC
        lda #<(addr)
        ldy #>(addr)
        jsr FSUB
.endmacro
.macro fmul addr
        lda #<(addr)
        ldy #>(addr)
        jsr FMULT
.endmacro
.macro fdiv addr                ; FAC = mem / FAC
        lda #<(addr)
        ldy #>(addr)
        jsr FDIV
.endmacro
.macro fcmp addr                ; A = 0 equal, 1 FAC greater, $FF less
        lda #<(addr)
        ldy #>(addr)
        jsr FCOMP
.endmacro
.macro need_float               ; a FLOAT function: ERROR 0 in INTEGER
        jsr chk_float
.endmacro
.macro int_too lbl              ; INTEGER mode has its own: there
        lda imode
        beq :+
        jmp lbl
:
.endmacro

SX = stk                        ; the stack's slots
SY = stk + SLOT
SZ = stk + 2*SLOT
ST = stk + 3*SLOT
SL = stk + 4*SLOT

chk_float:
        lda imode
        bne :+
        rts
:       ldx #0
        jmp calc_err

; calc_reset: everything as new: FLOAT, DEG, FIX 4; HEX, 16 bits, 2's;
; the stack, the registers, the program cleared
calc_reset:
        ldx #0
        txa
:       sta st_begin,x
        sta st_begin+$100,x
        sta st_begin+$200,x
        sta st_begin+$300,x
        sta st_begin+ST_LEN-$100,x
        inx
        bne :-
        sta ent                 ; nothing being typed, no HYP waiting
        sta hyp
        sta shift
        ldx #3
:       lda txt_magic,x
        sta st_magic,x
        dex
        bpl :-
        lda #4
        sta ddig
        lda #16
        sta wsize
        lda #1
        sta lift
        lda #$FF
        sta kp_shift
        jsr int_setws
        jmp kp_load

; seed_ran: RAN# started from the clock: RND of a negative number
seed_ran:
        lda TIME+2
        ldy TIME+1
        ora #$80                ; (negative, not 0)
        jsr GIVAYF
        jmp RND

; ---------------------------------------------------------------------------
; The stack (8-byte slots, whatever they hold)

; push: T = Z, Z = Y, Y = X
push:   ldx #3*SLOT-1
:       lda stk,x
        sta stk+SLOT,x
        dex
        bpl :-
        rts

; push_if: push when the stack lift is on
push_if:
        lda lift
        beq :+
        jmp push
:       rts

; drop: Y = Z, Z = T (T stays)
drop:   ldx #0
:       lda stk+2*SLOT,x
        sta stk+SLOT,x
        inx
        cpx #2*SLOT
        bne :-
        rts

; save_lx: LAST X = X
save_lx:
        ldx #SLOT-1
:       lda SX,x
        sta SL,x
        dex
        bpl :-
        rts

; x_zero: X = 0
x_zero: lda #0
        ldx #SLOT-1
:       sta SX,x
        dex
        bpl :-
        rts

lift_on:
        lda #1
        sta lift
        rts
lift_off:
        lda #0
        sta lift
        rts

; set1: a function of X: LAST X, X = FAC; set2: of Y and X: the stack
; drops; setx: X = FAC; push_fac: X = FAC after a lift (RCL, pi)
set2:   jsr save_lx
        jsr setx
        jsr drop
        jmp lift_on
set1:   jsr save_lx
setx:   fst SX
        ldx #SLOT-6             ; (the slot's other bytes 0)
        lda #0
:       sta SX+5,x
        dex
        bpl :-
        jmp lift_on
push_fac:
        fst tf9
        jsr push_if
        fld tf9
        jmp setx

a_nop:  rts

; ---------------------------------------------------------------------------
; Typing a number

; start_entry: the first key of a number: the stack lifted (if the lift
; is on), X 0, nothing typed yet
start_entry:
        lda ent
        bne @r
        jsr push_if
        jsr x_zero
        lda #1
        sta ent
        sta lift
        lda #0
        sta elen
        sta edot
        sta eneg
        sta exneg
        sta ex
        sta ex+1
@r:     rts

a_digit:
        lda act
        sec
        sbc #A_D0
        sta dg_k
        int_too i_digit
        cmp #10
        bcc :+
        rts
:       jsr start_entry
        lda ent
        cmp #2
        beq @exp
        ldx elen
        cpx #11
        bcs @r
        lda dg_k
        ora #'0'
        sta ebuf,x
        inc elen
@r:     rts
@exp:   lda ex+1                ; the exponent: 2 digits, the first goes
        sta ex
        lda dg_k
        sta ex+1
        rts

a_dot:  lda imode
        bne @r
        jsr start_entry
        lda ent
        cmp #1
        bne @r
        lda edot
        bne @r
        inc edot
        ldx elen
        bne :+
        lda #'0'
        sta ebuf
        inx
:       lda #'.'
        sta ebuf,x
        inx
        stx elen
@r:     rts

a_eex:  lda imode
        bne @r
        jsr start_entry
        lda ent
        cmp #1
        bne @r
        ldx elen                ; nothing typed: 1
        bne :+
        lda #'1'
        sta ebuf
        inc elen
:       lda #2
        sta ent
        lda #0
        sta ex
        sta ex+1
@r:     rts

a_chs:  lda ent
        beq @x
        lda imode
        bne @x
        lda ent
        cmp #2
        beq :+
        lda eneg
        eor #1
        sta eneg
        rts
:       lda exneg
        eor #1
        sta exneg
        rts
@x:     int_too i_chs
        lda SX                  ; 0 stays 0
        beq :+
        lda SX+1
        eor #$80
        sta SX+1
:       rts

; a_back: the back arrow: in PRGM mode the step out; typing: the last
; character out (all of it: as CLx); else CLx
a_back: lda prgm
        beq :+
        jmp prg_delete
:       lda ent
        bne :+
        jmp a_clx
:       lda imode
        beq :+
        jmp i_back
:       lda ent
        cmp #2
        bne @m
        lda #1                  ; the exponent: EEX undone (its digits too)
        sta ent
        rts
@m:     ldx elen
        beq @all
        dex
        stx elen
        lda ebuf,x
        cmp #'.'
        bne :+
        lda #0
        sta edot
:       cpx #0
        bne @r
@all:   lda #0
        sta ent
        jsr x_zero
        jmp lift_off
@r:     rts

; end_entry: a number typed is put into X (FLOAT: by BASIC's FIN)
end_entry:
        lda #0                  ; (a typed number too large: ERROR 0)
        sta in_act
        lda ent
        bne :+
        rts
:       lda imode
        beq :+
        lda #0
        sta ent
        rts
:       ldx #0
        ldy #0
:       cpy elen
        beq :+
        lda ebuf,y
        sta fbuf,x
        inx
        iny
        bne :-
:       lda ent
        cmp #2
        bne @z
        lda #'E'
        sta fbuf,x
        inx
        lda exneg
        beq :+
        lda #'-'
        sta fbuf,x
        inx
:       lda ex
        ora #'0'
        sta fbuf,x
        inx
        lda ex+1
        ora #'0'
        sta fbuf,x
        inx
@z:     lda #0
        sta fbuf,x
        sta ent
        jsr fin_buf
        lda eneg
        beq :+
        jsr NEGOP
:       jmp setx

; fin_buf: FAC = the number in fbuf (BASIC's FIN, through CHRGET)
fin_buf:
        lda #<(fbuf-1)
        sta TXTPTR
        lda #>(fbuf-1)
        sta TXTPTR+1
        jsr CHRGET
        jmp FIN

; fmt_entry: the number being typed, as typed, in obuf (INTEGER: X)
fmt_entry:
        lda imode
        beq :+
        lda #0
        jmp fmt_slot
:       ldx #0
        lda eneg
        beq :+
        lda #'-'
        sta obuf
        inx
:       ldy #0
:       cpy elen
        beq :+
        lda ebuf,y
        sta obuf,x
        inx
        iny
        bne :-
:       lda ent
        cmp #2
        bne @r
        lda #'E'
        sta obuf,x
        inx
        lda exneg
        beq :+
        lda #'-'
        sta obuf,x
        inx
:       lda ex
        ora #'0'
        sta obuf,x
        inx
        lda ex+1
        ora #'0'
        sta obuf,x
        inx
@r:     stx olen
        rts

; ---------------------------------------------------------------------------
; The display: a number as text in obuf, olen

; fmt_slot: the stack's slot at A (0 X, 8 Y ...) as text
fmt_slot:
        ldx imode
        beq :+
        jmp fmt_int
:       clc
        adc #<stk
        pha
        lda #>stk
        adc #0
        tay
        pla
        jsr MOVFM
; fmt_fac: FAC as text, in the display's format (FIX SCI ENG, ddig)
fmt_fac:
        jsr fac_digits
; fmt_dg: dg (the digits), sx (the exponent), fneg as text
fmt_dg: lda #0
        sta olen
        lda fneg
        beq :+
        lda #'-'
        jsr out
:       lda dmode
        beq @fix
        jmp fmt_sci
@fix:   lda nd                  ; FIX: too large or too small: SCI
        beq @fok
        lda sx
        bmi :+
        cmp #10
        bcs @tos2
        bcc @fok
:       clc
        adc ddig
        bpl @fok
@tos2:  jmp @tosci
@fok:   lda sx                  ; digits kept: sx + 1 + ddig, at most 10
        sec                     ; (the 1)
        adc ddig
        cmp #11
        bcc :+
        lda #10
:       jsr dg_round
        lda sx                  ; (rounding made it 10 digits)
        bmi :+
        cmp #10
        bcs @tos2
:       lda ddig                ; the decimals: ddig, at most 9 - sx
        sta tc
        lda sx
        bmi @int
        lda #9
        sec
        sbc sx
        cmp tc
        bcs :+
        sta tc
:       lda sx                  ; the integer part, commas every 3
        sta bn
        ldx #0
@ip:    lda dg,x
        ora #'0'
        jsr out
        lda bn
        beq @pt
        ldy nocomma
        bne :+
        jsr mod3
        bne :+
        lda #','
        jsr out
:       dec bn
        inx
        bne @ip
@int:   lda #'0'
        jsr out
@pt:    lda #'.'
        jsr out
        lda tc
        beq @r
        lda #1                  ; the decimals: dg[sx + i], i = 1..tc
        sta bn
:       lda sx
        clc
        adc bn
        jsr dg_at
        ora #'0'
        jsr out
        inc bn
        lda bn
        sec
        sbc #1
        cmp tc
        bcc :-
@r:     rts
@tosci: lda olen                ; (the sign stays)
        jmp fmt_sci

; mod3: Z set when bn is 3, 6 or 9 (a comma after this digit)
mod3:   lda bn
        cmp #3
        beq :+
        cmp #6
        beq :+
        cmp #9
:       rts

; dg_at: the digit at A (0 when outside 0-9)
dg_at:  cmp #10
        bcs :+
        tay
        lda dg,y
        rts
:       lda #0
        rts

; fmt_sci: SCI, ENG: ddig + 1 digits, d.ddd E-nn (ENG: the exponent a
; multiple of 3)
fmt_sci:
        lda ddig
        clc
        adc #1
        jsr dg_round
        lda #0
        sta bn                  ; the integer part's digits - 1
        lda dmode
        cmp #2
        bne @m
        lda sx                  ; ENG: sx mod 3
        clc
        adc #120                ; (positive, a multiple of 3 more)
:       cmp #3
        bcc :+
        sbc #3
        bcs :-
:       sta bn
        lda sx
        sec
        sbc bn
        sta sx
@m:     lda #0
        sta tc
@i:     lda tc                  ; the integer part: dg[0..bn]
        jsr dg_at
        ora #'0'
        jsr out
        lda tc
        inc tc
        cmp bn
        bcc @i
        lda #'.'
        jsr out
@d:     lda tc                  ; the decimals: to dg[ddig]
        cmp ddig
        beq :+
        bcs @e
:       jsr dg_at
        ora #'0'
        jsr out
        inc tc
        jmp @d
@e:     lda #'E'
        jsr out
        lda sx
        bpl :+
        lda #'-'
        jsr out
        lda #0
        sec
        sbc sx
:       ldy #'0'
:       cmp #10
        bcc :+
        sbc #10
        iny
        bne :-
:       pha
        tya
        jsr out
        pla
        ora #'0'
; out: A to obuf
out:    stx out_x
        ldx olen
        sta obuf,x
        inc olen
        ldx out_x
        rts

; fac_digits: FAC (destroyed) as its digits dg[0..9] (nd significant),
; the exponent sx (FAC = d0.d1d2... x 10^sx), its sign fneg; 0: nd 0
fac_digits:
        ldx #9
        lda #0
:       sta dg,x
        dex
        bpl :-
        sta nd
        sta sx
        sta fneg
        lda FACEXP
        bne :+
        rts
:       lda FACSGN
        and #$80
        sta fneg
        jsr ABS
        jmp bn_digits

; bn_digits: the digits of FAC (not 0, its sign taken), exact: its 32-bit
; mantissa put in a fixed-point number (bnb: 20 bytes of fraction, 16 of
; integer, low byte first: its lowest bit at bit FACEXP), divided or
; multiplied by 10 to 1-9.99..; then 11 digits taken, the 11th rounds.
; (BASIC's FOUT gives 9 digits: the 10th would always show 0)
BN_INT = 20                     ; the integer part's byte
bn_digits:
        ldx #BN_LEN-1
        lda #0
:       sta bnb,x
        dex
        bpl :-
        sta sx
        lda FACEXP              ; its byte, its shift
        lsr a
        lsr a
        lsr a
        tax
        lda FACHO+3
        sta bnb,x
        lda FACHO+2
        sta bnb+1,x
        lda FACHO+1
        sta bnb+2,x
        lda FACHO
        sta bnb+3,x
        stx blo                 ; (its lowest byte)
        txa
        clc
        adc #4
        sta bhi                 ; the highest byte (maybe 0)
        lda FACEXP
        and #7
        beq @big
        tay
@sh:    ldx blo                 ; (the 5 bytes shifted left)
        lda #5
        sta bcy
        clc
:       rol bnb,x
        inx
        dec bcy
        bne :-
        dey
        bne @sh
@big:   ldx bhi                 ; 10 or more: / 10
        cpx #BN_INT
        beq @b20
        bcc @small
        lda bnb,x               ; (its top byte 0: one lower)
        bne @div
        dec bhi
        jmp @big
@b20:   lda bnb+BN_INT
        cmp #10
        bcc @small
@div:   jsr bn_win
        jsr bn_div10
        inc sx
        jmp @big
@small: lda bnb+BN_INT          ; under 1: * 10
        bne @dig
        jsr bn_win
        jsr bn_mul10
        dec sx
        ldx bhi                 ; (it grew into the next byte)
        lda bnb+1,x
        beq @small
        inc bhi
        jmp @small
@dig:   lda #BN_INT             ; the digits: 11
        sta bhi
        jsr bn_win
        ldx #0
:       lda bnb+BN_INT
        sta dg11,x
        lda #0
        sta bnb+BN_INT
        txa
        pha
        jsr bn_mul10
        pla
        tax
        inx
        cpx #11
        bcc :-
        lda dg11+10             ; the 11th rounds
        cmp #5
        ldx #9
:       lda dg11,x
        adc #0
        cmp #10
        bcc :+
        lda #0                  ; (carry stays set)
:       sta dg,x
        dex
        bpl :--
        bcc :+
        lda #1                  ; 9.999999999|5: 10
        sta dg
        inc sx
:       ldx #10                 ; nd: the trailing 0s not counted
:       dex
        beq :+
        lda dg,x
        beq :-
:       inx
        stx nd
        rts

; bn_win: blo, the window's lowest byte: bhi - 9 (72 bits are enough
; for 11 digits)
bn_win: lda bhi
        sec
        sbc #9
        bcs :+
        lda #0
:       sta blo
        rts

; bn_div10: bnb (blo-bhi) / 10
bn_div10:
        ldx bhi
        lda #0
@b:     ldy #8
:       asl bnb,x
        rol a
        cmp #10
        bcc :+
        sbc #10
        inc bnb,x
:       dey
        bne :--
        dex
        bmi :+
        cpx blo
        bcs @b
:       rts

; bn_mul10: bnb (blo-bhi) * 10, the carry into bhi + 1 (if not past the
; integer byte)
bn_mul10:
        ldx blo
        lda #0
        sta bcy
@b:     lda bnb,x               ; b * 10 + carry: (b * 4 + b) * 2
        sta bt
        lda #0
        sta bt+1
        asl bt
        rol bt+1
        asl bt
        rol bt+1
        lda bt
        clc
        adc bnb,x
        sta bt
        bcc :+
        inc bt+1
:       asl bt
        rol bt+1
        lda bt
        clc
        adc bcy
        sta bnb,x
        lda bt+1
        adc #0
        sta bcy
        inx
        cpx bhi
        bcc @b
        beq @b
        cpx #BN_INT+1
        bcs :+
        lda bcy
        sta bnb,x
:       rts

; dg_round: keep the first A digits of dg (1-10), rounded; sx up when
; it carries (9.99 -> 10.0)
dg_round:
        sta tc2
        cmp nd
        bcs @r
        tax
        lda dg,x
        cmp #5
        php                     ; (carry: up)
:       lda #0
        sta dg,x
        inx
        cpx #10
        bcc :-
        plp
        bcc @set
        ldx tc2
@up:    dex
        bmi @carry
        inc dg,x
        lda dg,x
        cmp #10
        bcc @set
        lda #0
        sta dg,x
        beq @up
@carry: lda #1
        sta dg
        inc sx
@set:   lda tc2
        sta nd
@r:     rts

; ---------------------------------------------------------------------------
; The stack's keys (both modes)

a_enter:
        jsr push
        jmp lift_off

a_clx:  jsr x_zero
        jmp lift_off

a_rdn:  ldx #SLOT-1             ; X Y Z T <- Y Z T X
:       lda SX,x
        pha
        lda SY,x
        sta SX,x
        lda SZ,x
        sta SY,x
        lda ST,x
        sta SZ,x
        pla
        sta ST,x
        dex
        bpl :-
        jmp lift_on

a_rup:  ldx #SLOT-1             ; X Y Z T <- T X Y Z
:       lda ST,x
        pha
        lda SZ,x
        sta ST,x
        lda SY,x
        sta SZ,x
        lda SX,x
        sta SY,x
        pla
        sta SX,x
        dex
        bpl :-
        jmp lift_on

a_xy:   ldx #SLOT-1
:       lda SX,x
        ldy SY,x
        sta SY,x
        tya
        sta SX,x
        dex
        bpl :-
        jmp lift_on

a_lstx: jsr push_if
        ldx #SLOT-1
:       lda SL,x
        sta SX,x
        dex
        bpl :-
        jmp lift_on

; the four operations: Y op X
a_add:  int_too i_add
        fld SX
        fadd SY
        jmp set2
a_sub:  int_too i_sub
        fld SX
        fsub SY
        jmp set2
a_mul:  int_too i_mul
        fld SX
        fmul SY
        jmp set2
a_div:  int_too i_div
        fld SX
        fdiv SY
        jmp set2

; ---------------------------------------------------------------------------
; The registers: STO, RCL, with + - * / (arg: the register in bits 0-4,
; the operation in 5-7)

; reg_of: zq = the register arg names ((i): the one I names); ERROR 3
reg_of: lda arg
        and #$1F
        cmp #REG_I+1
        bcc :+
        jsr i_small             ; (i): I's value
:       cmp #REG_I+1
        bcs i_bad
        asl a
        asl a
        asl a
        clc
        adc #<regs
        sta zq
        lda #>regs
        adc #0
        sta zq+1
        rts

; i_small: A = I's value as a small integer (0-255: FLOAT its size, the
; fraction left out); else ERROR 3
i_small:
        lda imode
        beq @fl
        ldx #SLOT-1             ; INTEGER: its low byte, the rest 0
:       ldy regs+REG_I*SLOT,x
        bne i_bad
        dex
        bne :-
        lda regs+REG_I*SLOT
        rts
@fl:    fld regs+REG_I*SLOT
        jsr ABS
        jsr QINT                ; (a 32-bit integer, FACHO..FACHO+3)
        lda FACHO
        ora FACHO+1
        ora FACHO+2
        bne i_bad
        lda FACHO+3
        rts
i_bad:  ldx #3
        jmp calc_err

a_sto:  jsr reg_of
        lda arg
        lsr a
        lsr a
        lsr a
        lsr a
        lsr a
        bne @op
        ldy #SLOT-1
:       lda SX,y
        sta (zq),y
        dey
        bpl :-
        jmp lift_on
@op:    sta aop
        lda imode
        beq :+
        jmp i_sto_op
:       fld SX                  ; FAC = X; mem op FAC: R op X
        jsr fop_zq
        ldx zq
        ldy zq+1
        jsr MOVMF
        jmp lift_on

a_rcl:  jsr reg_of
        lda arg
        lsr a
        lsr a
        lsr a
        lsr a
        lsr a
        bne @op
        jsr push_if
        ldy #SLOT-1
:       lda (zq),y
        sta SX,y
        dey
        bpl :-
        jmp lift_on
@op:    sta aop
        lda imode
        beq :+
        jmp i_rcl_op
:       lda zq                  ; FAC = R; X op FAC
        ldy zq+1
        jsr MOVFM
        lda #<SX
        sta zq
        lda #>SX
        sta zq+1
        jsr fop_zq
        jmp set1

; fop_zq: FAC = mem(zq) op FAC, op aop: 1 + 2 - 3 * 4 /; an overflow in
; it is ERROR 1 (in_sto)
fop_zq: lda #1
        sta in_sto
        jsr @op
        lda #0
        sta in_sto
        rts
@op:    lda aop
        ldx #<FADD
        ldy #>FADD
        cmp #1
        beq @go
        ldx #<FSUB
        ldy #>FSUB
        cmp #2
        beq @go
        ldx #<FMULT
        ldy #>FMULT
        cmp #3
        beq @go
        ldx #<FDIV
        ldy #>FDIV
@go:    stx jv
        sty jv+1
        lda zq
        ldy zq+1
        jmp (jv)

; ---------------------------------------------------------------------------
; Functions of X

a_sqrt: int_too i_sqrt
        fld SX
        jsr SQR
        jmp set1
a_sq:   need_float
        fld SX
        fmul SX
        jmp set1
a_inv:  need_float
        fld SX
        fdiv FONE
        jmp set1
a_ln:   need_float
        fld SX
        jsr LOG
        jmp set1
a_exp:  need_float
        fld SX
        jsr EXP
        jmp set1
a_log:  need_float
        fld SX
        jsr LOG
        fmul c_rln10
        jmp set1
a_alog: need_float
        fld SX
        fmul c_ln10
        jsr EXP
        jmp set1
a_pow:  need_float              ; Y ^ X
        lda #<SY
        ldy #>SY
        jsr CONUPK
        fld SX
        lda FACEXP
        jsr FPWRT
        jmp set2
a_pct:  need_float              ; Y * X / 100, Y stays
        fld SX
        fmul SY
        fmul c_0p01
        jsr save_lx
        jmp setx
a_dpct: need_float              ; 100 (X - Y) / Y, Y stays
        fld SY
        fsub SX
        fmul c_100
        fst tf1
        fld SY
        fdiv tf1
        jsr save_lx
        jmp setx
a_abs:  int_too i_abs
        fld SX
        jsr ABS
        jmp set1
a_int:  need_float
        fld SX
        jsr fint
        jmp set1
a_frac: need_float
        fld SX
        jsr fint
        fsub SX
        jmp set1

; fint: FAC = its integer part (towards 0; BASIC's INT is the floor)
fint:   lda FACSGN
        bpl :+
        jsr NEGOP
        jsr INT
        jmp NEGOP
:       jmp INT

a_pi:   need_float
        fld PIVAL
        jmp push_fac
a_ran:  need_float
        fld FONE
        jsr RND
        jmp push_fac

; a_rnd: X rounded as it is shown
a_rnd:  need_float
        lda #1
        sta nocomma
        lda #0
        jsr fmt_slot
        lda #0
        sta nocomma
        ldx olen
        lda #0
        sta obuf,x
        ldx #0                  ; (fbuf: obuf without its sign)
        lda obuf
        cmp #'-'
        bne :+
        inx
:       ldy #0
:       lda obuf,x
        sta fbuf,y
        beq :+
        inx
        iny
        bne :-
:       jsr fin_buf
        lda obuf
        cmp #'-'
        bne :+
        jsr NEGOP
:       jmp set1

a_fix:  lda #0
        .byte $2C
a_sci:  lda #1
        .byte $2C
a_eng:  lda #2
        sta dmode
        lda arg
        sta ddig
        rts
a_deg:  lda #0
        .byte $2C
a_rad:  lda #1
        .byte $2C
a_grd:  lda #2
        sta angm
        rts

a_clr:  ldx #NREGS*SLOT-1
        lda #0
:       sta regs,x
        dex
        bpl :-
        rts
a_cls:  ldx #6*SLOT-1           ; R0-R5 and the stack
        lda #0
:       sta regs,x
        dex
        bpl :-
        ldx #4*SLOT-1
:       sta stk,x
        dex
        bpl :-
        rts

; ---------------------------------------------------------------------------
; Angles

; to_deg: FAC in the angle mode to degrees (GRAD: * 0.9); to_rad: radians
to_deg: lda angm
        cmp #2
        bne :+
        fmul c_0p9
:       rts
to_rad: lda angm
        cmp #1
        beq :+
        jsr to_deg
        fmul c_d2r
:       rts
; from_rad: radians to the angle mode
from_rad:
        lda angm
        cmp #1
        beq :+
        fmul c_r2d
        lda angm
        cmp #2
        bne :+
        fmul c_10o9
:       rts

; sin_d: FAC = SIN(FAC), FAC in degrees: brought to 0-90 first (exact at
; 0, 90, 180 ...)
sin_d:  fst tf1
        fmul c_1o360            ; r = d - 360 INT(d / 360)
        jsr INT
        fmul c_360
        fsub tf1
        fst tf1
        lda #0
        sta sneg
        fld c_180               ; r >= 180: r - 180, negative
        fcmp tf1
        beq :+
        bpl :++
:       fld c_180
        fsub tf1
        fst tf1
        inc sneg
:       fld tf1                 ; r > 90: 180 - r
        fcmp c_90
        bmi :+
        beq @one
        fld tf1
        fsub c_180
        fst tf1
:       fld tf1
        lda FACEXP
        beq @sign               ; 0
        fcmp c_90
        beq @one
        fld tf1
        fmul c_d2r
        jsr SIN
        jmp @sign
@one:   fld FONE
@sign:  lda sneg
        beq :+
        jsr NEGOP
:       rts

; f_sin, f_cos: FAC = their value at FAC (in the angle mode)
f_sin:  lda angm
        cmp #1
        bne :+
        jmp SIN
:       jsr to_deg
        jmp sin_d
f_cos:  lda angm
        cmp #1
        bne :+
        jmp COS
:       jsr to_deg
        fadd c_90
        jmp sin_d

a_sin:  need_float
        fld SX
        jsr f_sin
        jmp set1
a_cos:  need_float
        fld SX
        jsr f_cos
        jmp set1
a_tan:  need_float
        fld SX
        jsr f_cos
        fst tf2
        fld SX
        jsr f_sin
        fst tf3
        fld tf2
        fdiv tf3                ; sin / cos (cos 0: ERROR 0)
        jmp set1

; f_asin: FAC = ASIN(FAC), radians: ATN(x / SQR(1 - x*x)); 1: pi/2
f_asin: fst tf1
        fmul tf1
        fsub FONE
        lda FACEXP
        bne :+
        fld PI2                 ; +-1
        lda tf1+1
        bpl @r
        jmp NEGOP
:       jsr SQR
        fdiv tf1
        jmp ATN
@r:     rts

a_asin: need_float
        fld SX
        jsr f_asin
        jsr from_rad
        jmp set1
a_acos: need_float              ; pi/2 - ASIN
        fld SX
        jsr f_asin
        fsub PI2
        jsr from_rad
        jmp set1
a_atan: need_float
        fld SX
        jsr ATN
        jsr from_rad
        jmp set1

; ->RAD, ->DEG
a_torad:
        need_float
        fld SX
        fmul c_d2r
        jmp set1
a_todeg:
        need_float
        fld SX
        fmul c_r2d
        jmp set1

; ->P: x (X), y (Y) to r (X), the angle (Y)
a_top:  need_float
        fld SX
        fmul SX
        fst tf1
        fld SY
        fmul SY
        fadd tf1
        jsr SQR
        fst tf4                 ; r
        jsr atan2               ; the angle of (X, Y)
        jsr from_rad
        fst SY
        jsr save_lx
        fld tf4
        jmp setx

; atan2: FAC = the angle of the point (x X, y Y), radians, -pi to pi
atan2:  lda SX
        bne @x
        fld PI2                 ; x 0: pi/2, -pi/2, 0
        lda SY
        bne :+
        fld c_0
        rts
:       lda SY+1
        bpl :+
        jmp NEGOP
:       rts
@x:     fld SX
        fdiv SY                 ; y / x
        jsr ATN
        lda SX+1
        bpl @r                  ; x < 0: + pi (y >= 0) or - pi
        lda SY+1
        bmi :+
        fadd PIVAL
        rts
:       fst tf1
        fld PIVAL
        fsub tf1
@r:     rts

; ->R: r (X), the angle (Y) to x (X), y (Y)
a_tor:  need_float
        fld SY
        jsr f_cos
        fmul SX
        fst tf4
        fld SY
        jsr f_sin
        fmul SX
        fst SY
        jsr save_lx
        fld tf4
        jmp setx

; ->H.MS: hours to H.MMSS; ->H: back (the seconds rounded to 1E-5 first)
a_tohms:
        need_float
        fld SX
        jsr ABS
        fmul c_3600             ; S, rounded
        fmul c_1e5
        fadd FHALF
        jsr INT
        fmul c_1em5
        fst tf1
        fadd c_5em6             ; H = INT((S + 5E-6) / 3600)
        fmul c_1o3600
        jsr INT
        fst tf2
        fmul c_3600             ; rem = S - 3600 H
        fsub tf1
        fst tf1
        fadd c_5em6             ; M = INT((rem + 5E-6) / 60)
        fmul c_1o60
        jsr INT
        fst tf3
        fmul c_60               ; s = rem - 60 M
        fsub tf1
        fmul c_1em4             ; H + M/100 + s/10000
        fst tf1
        fld tf3
        fmul c_0p01
        fadd tf1
        fadd tf2
        jmp hms_sign
a_toh:  need_float
        fld SX
        jsr ABS
        fst tf1
        jsr INT
        fst tf2                 ; H
        fsub tf1
        fmul c_100              ; f = (t - H) 100
        fst tf1
        fadd c_1em7
        jsr INT
        fst tf3                 ; M
        fsub tf1
        fmul c_100              ; s
        fmul c_1o3600
        fst tf1
        fld tf3
        fmul c_1o60
        fadd tf1
        fadd tf2
hms_sign:
        lda SX+1
        bpl :+
        jsr NEGOP
:       jmp set1

; ---------------------------------------------------------------------------
; Hyperbolic

; a_hyp, a_ahyp: HYP and HYP-1 wait for SIN, COS or TAN (act_key turns
; them into SINH .. ATANH); STOP: off
a_hyp:  lda #1
        .byte $2C               ; (skips the next lda)
a_ahyp: lda #2
        cmp hyp
        bne :+
        lda #0
:       sta hyp
        rts

; ex_pm: tf1 = e^x, FAC = e^-x (x in X)
ex_pm:  fld SX
        jsr EXP
        fst tf1
        fdiv FONE
        rts
a_sinh: need_float
        jsr ex_pm
        fsub tf1
        fmul FHALF
        jmp set1
a_cosh: need_float
        jsr ex_pm
        fadd tf1
        fmul FHALF
        jmp set1
a_tanh: need_float              ; (e^2x - 1) / (e^2x + 1)
        fld SX
        fadd SX
        jsr EXP
        fst tf1
        fadd FONE
        fst tf2
        fld FONE
        fsub tf1
        fst tf1
        fld tf2
        fdiv tf1
        jmp set1
a_asinh:                        ; LN(|x| + SQR(x*x + 1)), the sign of x
        need_float
        fld SX
        fmul SX
        fadd FONE
        jsr SQR
        fst tf1
        fld SX
        jsr ABS
        fadd tf1
        jsr LOG
        lda SX+1
        bpl :+
        jsr NEGOP
:       jmp set1
a_acosh:                        ; LN(x + SQR(x*x - 1))
        need_float
        fld SX
        fmul SX
        fsub FONE               ; (1 - x*x: then negated)
        jsr NEGOP
        jsr SQR
        fadd SX
        jsr LOG
        jmp set1
a_atanh:                        ; LN((1 + x) / (1 - x)) / 2
        need_float
        fld SX
        fadd FONE
        fst tf1
        fld SX
        fsub FONE               ; (FSUB: mem - FAC, so 1 - x)
        fdiv tf1
        jsr LOG
        fmul FHALF
        jmp set1

; ---------------------------------------------------------------------------
; x!, Cy,x, Py,x

; is_int: Z set when FAC is an integer (FAC kept in tf5)
is_int: fst tf5
        jsr INT
        fcmp tf5
        php
        fld tf5
        plp
        rts

a_fact: need_float
        fld SX
        jsr is_int
        bne @gamma
        lda FACSGN
        bmi @err
        fcmp c_70               ; 0-69: the product
        bpl @err
        jsr QINT
        lda FACHO+3
        sta cnt
        fld FONE
@p:     lda cnt
        beq @done
        fst tf1
        ldy cnt
        jsr SNGFLT
        fmul tf1
        dec cnt
        jmp @p
@done:  jmp set1
@err:   ldx #0
        jmp calc_err
@gamma: fadd FONE               ; z = x + 1; Gamma(z), z shifted up to 5
        fst tf1                 ; z
        fld FONE
        fst tf2                 ; the product
@up:    fld tf1
        fcmp c_5
        bpl @st
        fld tf1
        fmul tf2
        fst tf2
        fld tf1
        fadd FONE
        fst tf1
        jmp @up
@st:    fld tf1                 ; ln G = (z - .5) ln z - z + ln(2pi)/2
        jsr LOG                 ;  + 1/(12 z) - 1/(360 z^3) + .. 1/(1188 z^9)
        fst tf3
        fld FHALF
        fsub tf1
        fmul tf3
        fsub tf1                ; (z - (z - .5) ln z)
        jsr NEGOP
        fadd c_hlnpi2
        fst tf3
        fld tf1                 ; 1/z
        fdiv FONE
        fst tf4
        fmul tf4                ; 1/z^2
        fst tf5
        fmul c_1o1188           ; ((((w/1188 - 1/1680) w + 1/1260) w
        fsub c_1o1680           ;  - 1/360) w + 1/12) / z, w = 1/z^2
        jsr NEGOP
        fmul tf5
        fadd c_1o1260
        fmul tf5
        fsub c_1o360            ; (1/360 - ..)
        jsr NEGOP
        fmul tf5
        fadd c_1o12
        fmul tf4
        fadd tf3
        jsr EXP
        fst tf3
        fld tf2
        fdiv tf3                ; Gamma(z) / the product
        jmp set1

; cyx_ints: y (Y) and x (X) as 16-bit integers cy, cx16, 0 <= x <= y
cyx_ints:
        need_float
        fld SX
        jsr is_int
        bne @err
        lda FACSGN
        bmi @err
        fcmp c_65536
        bpl @err
        jsr QINT
        lda FACHO+3
        sta cx16
        lda FACHO+2
        sta cx16+1
        fld SY
        jsr is_int
        bne @err
        lda FACSGN
        bmi @err
        fcmp c_65536
        bpl @err
        jsr QINT
        lda FACHO+3
        sta cy
        lda FACHO+2
        sta cy+1
        lda cy                  ; x <= y
        cmp cx16
        lda cy+1
        sbc cx16+1
        bcc @err
        rts
@err:   ldx #0
        jmp calc_err

; Py,x = y (y-1) ... (y-x+1)
a_pyx:  jsr cyx_ints
        fld FONE
        fst tf1
@l:     lda cx16
        ora cx16+1
        beq @d
        jsr cy_fac
        fmul tf1
        fst tf1
        jsr cy_dec
        jsr cx_dec
        jmp @l
@d:     fld tf1
        jmp set2

; Cy,x = the product of (y - k + i) / i, i = 1..k, k = min(x, y - x)
a_cyx:  jsr cyx_ints
        lda cy                  ; k: y - x if smaller
        sec
        sbc cx16
        sta tt
        lda cy+1
        sbc cx16+1
        sta tt+1
        cmp cx16+1
        bne :+
        lda tt
        cmp cx16
:       bcs :+
        lda tt
        sta cx16
        lda tt+1
        sta cx16+1
:       fld FONE
        fst tf1
        lda #0
        sta ci
        sta ci+1
@l:     lda ci                  ; i = 1..k: * (y - k + i) / i
        cmp cx16
        bne :+
        lda ci+1
        cmp cx16+1
        beq @d
:       inc ci
        bne :+
        inc ci+1
:       lda cy                  ; y - k + i
        sec
        sbc cx16
        tax
        lda cy+1
        sbc cx16+1
        tay
        txa
        clc
        adc ci
        tax
        tya
        adc ci+1
        jsr giv16               ; FAC = A (high) X (low), unsigned
        fmul tf1
        fst tf1
        lda ci+1
        ldx ci
        jsr giv16
        fdiv tf1
        fst tf1
        jmp @l
@d:     fld tf1
        jmp set2

cy_fac: lda cy+1
        ldx cy
; giv16: FAC = A (high) X (low), 0-65535
giv16:  sta tt+1
        stx tt
        ldy tt
        jsr GIVAYF              ; (signed: 32768 and more: + 65536)
        lda tt+1
        bpl :+
        fadd c_65536
:       rts
cy_dec: lda cy
        bne :+
        dec cy+1
:       dec cy
        rts
cx_dec: lda cx16
        bne :+
        dec cx16+1
:       dec cx16
        rts

; ---------------------------------------------------------------------------
; Statistics: R0 n, R1 sum x, R2 sum x^2, R3 sum y, R4 sum y^2, R5 sum xy

R0 = regs
R1 = regs + SLOT
R2 = regs + 2*SLOT
R3 = regs + 3*SLOT
R4 = regs + 4*SLOT
R5 = regs + 5*SLOT

a_splus:
        need_float
        lda #1
        .byte $2C
a_sminus:
        lda #2
        sta aop                 ; (fop_zq: + or -)
        need_float
        fld FONE
        lda #R0-regs
        jsr st_acc
        fld SX
        lda #R1-regs
        jsr st_acc
        fld SX
        fmul SX
        lda #R2-regs
        jsr st_acc
        fld SY
        lda #R3-regs
        jsr st_acc
        fld SY
        fmul SY
        lda #R4-regs
        jsr st_acc
        fld SX
        fmul SY
        lda #R5-regs
        jsr st_acc
        jsr save_lx
        fld R0
        jsr setx
        jmp lift_off

; st_acc: the register at regs + A: R op FAC (aop + or -)
st_acc: clc
        adc #<regs
        sta zq
        lda #>regs
        adc #0
        sta zq+1
        lda aop                 ; R - FAC: FSUB is mem - FAC
        jsr fop_zq
        ldx zq
        ldy zq+1
        jmp MOVMF

; st_need: ERROR 2 when n < A
st_need:
        sta tt
        fld R0
        jsr QINT
        lda FACHO
        ora FACHO+1
        ora FACHO+2
        bne :+
        lda FACHO+3
        cmp tt
        bcc @e
:       rts
@e:     ldx #2
        jmp calc_err

; st_out: X = tf1, Y = tf2, the stack lifted (twice)
st_out: jsr push_if
        jsr push
        fld tf2
        fst SY
        fld tf1
        jmp setx

a_mean: need_float
        lda #1
        jsr st_need
        fld R0
        fdiv R1
        fst tf1
        fld R0
        fdiv R3
        fst tf2
        jmp st_out

; st_mnp: M = n Sx2 - Sx^2 (tf6), N = n Sy2 - Sy^2 (tf7), P = n Sxy - Sx Sy
; (tf8)
st_mnp: fld R1
        fmul R1
        fst tf1
        fld R0
        fmul R2
        fsub tf1                ; (Sx^2 - n Sx2, negated)
        jsr NEGOP
        fst tf6
        fld R3
        fmul R3
        fst tf1
        fld R0
        fmul R4
        fsub tf1
        jsr NEGOP
        fst tf7
        fld R1
        fmul R3
        fst tf1
        fld R0
        fmul R5
        fsub tf1
        jsr NEGOP
        fst tf8
        rts

a_sdev: need_float              ; s = SQR(M / (n (n - 1)))
        lda #2
        jsr st_need
        jsr st_mnp
        fld R0
        fsub FONE
        jsr NEGOP
        fmul R0
        fst tf3
        fld tf3
        fdiv tf6
        jsr SQR
        fst tf1
        fld tf3
        fdiv tf7
        jsr SQR
        fst tf2
        jmp st_out

; lr_ab: A (slope, tf2) = P / M, B (tf1) = (Sy - A Sx) / n
lr_ab:  lda #2
        jsr st_need
        jsr st_mnp
        lda tf6                 ; M = 0: ERROR 2
        bne :+
        ldx #2
        jmp calc_err
:       fld tf6
        fdiv tf8
        fst tf2
        fmul R1
        fsub R3
        fst tf1
        fld R0
        fdiv tf1
        fst tf1
        rts

a_lr:   need_float
        jsr lr_ab
        jmp st_out

a_yr:   need_float              ; y^ = A x + B (X), r = P / SQR(M N) (Y)
        jsr lr_ab
        fld SX
        fmul tf2
        fadd tf1
        fst tf3
        fld tf6
        fmul tf7
        jsr SQR
        fdiv tf8
        fst tf2
        jsr save_lx
        jsr push
        fld tf2
        fst SY
        fld tf3
        jmp setx

; ---------------------------------------------------------------------------
; Constants (MFLPT)

        .segment "RODATA"
c_0:      .byte $00, $00, $00, $00, $00
c_10:     .byte $84, $20, $00, $00, $00
c_70:     .byte $87, $0C, $00, $00, $00
c_100:    .byte $87, $48, $00, $00, $00
c_180:    .byte $88, $34, $00, $00, $00
c_360:    .byte $89, $34, $00, $00, $00
c_90:     .byte $87, $34, $00, $00, $00
c_60:     .byte $86, $70, $00, $00, $00
c_3600:   .byte $8C, $61, $00, $00, $00
c_65536:  .byte $91, $00, $00, $00, $00
c_ln10:   .byte $82, $13, $5D, $8D, $DE
c_rln10:  .byte $7F, $5E, $5B, $D8, $A9
c_0p9:    .byte $80, $66, $66, $66, $66
c_10o9:   .byte $81, $0E, $38, $E3, $8E
c_0p01:   .byte $7A, $23, $D7, $0A, $3D
c_1e5:    .byte $91, $43, $50, $00, $00
c_1em5:   .byte $70, $27, $C5, $AC, $47
c_1em4:   .byte $73, $51, $B7, $17, $59
c_5em6:   .byte $6F, $27, $C5, $AC, $47
c_1em7:   .byte $69, $56, $BF, $94, $D6
c_d2r:    .byte $7B, $0E, $FA, $35, $13
c_r2d:    .byte $86, $65, $2E, $E0, $D3
c_1o360:  .byte $78, $36, $0B, $60, $B6
c_1o60:   .byte $7B, $08, $88, $88, $89
c_1o3600: .byte $75, $11, $A2, $B3, $C5
c_1o12:   .byte $7D, $2A, $AA, $AA, $AB
c_1o1260: .byte $76, $50, $0D, $00, $D0
c_1o1680: .byte $76, $1C, $09, $C0, $9C
c_1o1188: .byte $76, $5C, $A8, $F1, $59
c_5:      .byte $83, $20, $00, $00, $00
c_hlnpi2: .byte $80, $6B, $3F, $8E, $43
c_256:    .byte $89, $00, $00, $00, $00
c_half:   .byte $80, $00, $00, $00, $00
txt_magic: .byte "CAL1"
        .segment "HICODE"

        .segment "BSS"
ent:     .res 1                 ; typing a number: 1 its digits, 2 the exponent
ebuf:    .res 12                ; the digits and the point typed
elen:    .res 1
edot:    .res 1
eneg:    .res 1
exneg:   .res 1
ex:      .res 2                 ; the exponent's two digits
fbuf:    .res 24                ; a number for FIN
dg:      .res 10                ; a number's digits (fac_digits)
nd:      .res 1
sx:      .res 1
fneg:    .res 1
dg_k:    .res 1
tc2:     .res 1
out_x:   .res 1
nocomma: .res 1
sneg:    .res 1
aop:     .res 1
cnt:     .res 1
cy:      .res 2
cx16:    .res 2
ci:      .res 2
BN_LEN = 37
bnb:       .res BN_LEN
bhi:       .res 1
blo:       .res 1
bcy:       .res 1
bt:        .res 2
dg11:      .res 11
tf1:     .res 5                 ; floating point scratch
tf2:     .res 5
tf3:     .res 5
tf4:     .res 5
tf5:     .res 5
tf6:     .res 5
tf7:     .res 5
tf8:     .res 5
tf9:     .res 5
        .segment "HICODE"
