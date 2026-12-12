; ===========================================================================
; calc_int.inc - CALC's INTEGER mode (calc.s), the programmer's calculator:
; HEX DEC OCT BIN, word sizes 1-64, 2's and 1's complement and unsigned,
; the carry (C, flag 4) and out of range (G, flag 5), the bit operations,
; the double ones (DBL* DBL/ DBLR).
;
; An integer is the 8 bytes of a stack slot, low byte first, always kept
; within the word size (wmask). The work is done in ia, ib (8 bytes) and
; ic (16: a product, a dividend): ia op ib -> ia.
; Errors: ERROR 0 division by 0, a root of a negative, DBL/'s quotient too
; large; ERROR 2 a bit number, a count or a word size out of range.
; ===========================================================================

.macro rol8 b                   ; 8 bytes rotated left (carry in at bit 0)
        rol b
        rol b+1
        rol b+2
        rol b+3
        rol b+4
        rol b+5
        rol b+6
        rol b+7
.endmacro
.macro rol16 b
        rol8 b
        rol8 b+8
.endmacro

CM_2S  = 0                      ; cmode: 2's complement
CM_1S  = 1                      ;        1's complement
CM_UNS = 2                      ;        unsigned
FL_C   = $10                    ; flags+0: flag 4, the carry
FL_G   = $20                    ;          flag 5, out of range

; ---------------------------------------------------------------------------
; The word size

; int_setws: wsize (1-64) into wmask, the sign bit (wbyte, wbit), the bit
; above it (cbyte, cbit; wsize 64: none), then the stack and LAST X within it
int_setws:
        ldx #0
        lda wsize
@m:     cmp #8
        bcc :+
        sbc #8
        tay
        lda #$FF
        sta wmask,x
        tya
        inx
        cpx #8
        bne @m
        beq @sg
:       tay                     ; the byte with the top bit: (1 << n) - 1
        lda lowbits,y
        sta wmask,x
        inx
        lda #0
:       cpx #8
        bcs @sg
        sta wmask,x
        inx
        bne :-
@sg:    ldx wsize               ; the sign bit: wsize - 1
        dex
        txa
        and #7
        tay
        lda bits,y
        sta wbit
        txa
        lsr a
        lsr a
        lsr a
        sta wbyte
        lda wsize               ; the bit above: wsize (if under 64)
        and #7
        tay
        lda bits,y
        sta cbit
        lda wsize
        lsr a
        lsr a
        lsr a
        sta cbyte
        lda imode               ; (FLOAT: its numbers left alone)
        beq @r
        lda #4*SLOT             ; X Y Z T, LAST X masked
@s:     sta isl
        tax
        ldy #0
:       lda stk,x
        and wmask,y
        sta stk,x
        inx
        iny
        cpy #8
        bne :-
        lda isl
        sec
        sbc #SLOT
        bcs @s
@r:     rts
lowbits: .byte 0, 1, 3, 7, 15, 31, 63, 127

; ---------------------------------------------------------------------------
; Moving and testing

; ld_ia, ld_ib: the stack's slot A (0 X, 8 Y ...) into ia, ib
ld_ia:  tax
        ldy #0
:       lda stk,x
        sta ia,y
        inx
        iny
        cpy #8
        bne :-
        rts
ld_ib:  tax
        ldy #0
:       lda stk,x
        sta ib,y
        inx
        iny
        cpy #8
        bne :-
        rts

; st_x: X = ia (masked)
st_x:   jsr mask_a
        ldx #7
:       lda ia,x
        sta SX,x
        dex
        bpl :-
        rts

mask_a: ldx #7
:       lda ia,x
        and wmask,x
        sta ia,x
        dex
        bpl :-
        rts
mask_b: ldx #7
:       lda ib,x
        and wmask,x
        sta ib,x
        dex
        bpl :-
        rts

; sign_a, sign_b: Z clear when its sign bit is set (any mode)
sign_a: ldx wbyte
        lda ia,x
        and wbit
        rts
sign_b: ldx wbyte
        lda ib,x
        and wbit
        rts

; zero_a: Z set when ia is 0
zero_a: lda #0
        ldx #7
:       ora ia,x
        dex
        bpl :-
        tax
        rts

neg_a:  sec                     ; ia = -ia (64 bits)
        ldx #0
:       lda #0
        sbc ia,x
        sta ia,x
        inx
        txa
        eor #8
        bne :-
        rts
neg_b:  sec
        ldx #0
:       lda #0
        sbc ib,x
        sta ib,x
        inx
        txa
        eor #8
        bne :-
        rts
not_a:  ldx #7
:       lda ia,x
        eor #$FF
        sta ia,x
        dex
        bpl :-
        rts

; ineg: ia = -ia in the complement mode (1's: its complement), masked
ineg:   lda cmode
        cmp #CM_1S
        bne :+
        jsr not_a
        jmp mask_a
:       jsr neg_a
        jmp mask_a

; mag_a, mag_b: its size (signed modes, negative: negated); isgn
; toggled for a negative one
mag_a:  lda cmode
        cmp #CM_UNS
        beq @r
        jsr sign_a
        beq @r
        jsr ineg
        lda isgn
        eor #1
        sta isgn
@r:     rts
mag_b:  ldx #7                  ; (through ia)
:       lda ia,x
        pha
        lda ib,x
        sta ia,x
        dex
        bpl :-
        jsr mag_a
        ldx #0
:       lda ia,x
        sta ib,x
        pla
        sta ia,x
        inx
        cpx #8
        bne :-
        rts

; flag setters: carry set / clear -> C; set_g / clr_g
set_c:  lda flags
        ora #FL_C
        bcs :+
        and #<~FL_C
:       sta flags
        rts
set_g:  lda flags
        ora #FL_G
        sta flags
        rts
clr_g:  lda flags
        and #<~FL_G
        sta flags
        rts
; get_c: carry = C
get_c:  lda flags
        and #FL_C
        cmp #1
        rts

; bit_at: A the bit number (0-63): X its byte, A its mask
bit_at: pha
        lsr a
        lsr a
        lsr a
        tax
        pla
        and #7
        tay
        lda bits,y
        rts

; cnt_x: X's value as a count 0-A (else ERROR 2), in A (and icnt)
cnt_x:  sta icnt
        lda #0
        jsr ld_ia
        jsr mag_a               ; (negative: its size)
        ldx #7
:       lda ia,x
        bne err2
        dex
        bne :-
        lda ia
        cmp icnt
        beq :+
        bcs err2
:       sta icnt
        rts
err2:   ldx #2
        jmp calc_err
err0:   ldx #0
        jmp calc_err

; iset1: a function of X: LAST X, X = ia; iset2: of Y and X: the stack
; drops
iset2:  jsr save_lx
        jsr st_x
        jsr drop
        jmp lift_on
iset1:  jsr save_lx
        jsr st_x
        jmp lift_on

; binop: ia = Y, ib = X (masked) for an operation of two
binop:  lda #SLOT
        jsr ld_ia
        lda #0
        jsr ld_ib
        jsr mask_a
        jmp mask_b

; ---------------------------------------------------------------------------
; Typing: a digit shifted into X (if it fits the word: else left out)

i_digit:
        ldx ibase
        lda dg_k
        cmp base_n,x
        bcs @r
        jsr start_entry         ; (X 0 at the first)
        lda #0
        jsr ld_ia
        ldx ibase
        lda base_n,x
        jsr mul_small           ; ia * base + digit
        bcs @r                  ; (past 64 bits)
        lda ia
        clc
        adc dg_k
        sta ia
        bcc @fit
        ldx #1
:       inc ia,x
        bne @fit
        inx
        cpx #8
        bne :-
        rts                     ; (past 64 bits)
@fit:   ldx #7                  ; past the word: left out
:       lda wmask,x
        eor #$FF
        and ia,x
        bne @r
        dex
        bpl :-
        jsr st_x
@r:     rts
base_n: .byte 16, 10, 8, 2

; mul_small: ia = ia * A (A 2-16); carry set when past 64 bits
mul_small:
        sta itmp
        lda #0
        sta icy
        ldx #0
@b:     lda ia,x                ; a byte times A, plus the carry byte
        sta imul
        lda #0
        sta imul+1
        lda icy
        ldy itmp
:       clc
        adc imul
        bcc :+
        inc imul+1
:       dey
        bne :--
        sta ia,x
        lda imul+1
        sta icy
        inx
        cpx #8
        bne @b
        lda icy
        cmp #1
        rts

; i_back: while typing: the last digit out (X / the base)
i_back: lda #0
        jsr ld_ia
        ldx ibase
        lda base_n,x
        jsr div_small
        jsr st_x
        jsr zero_a
        bne :+
        lda #0                  ; nothing left: as CLx
        sta ent
        jmp lift_off
:       rts

; div_small: ia = ia / A (unsigned), the remainder in A
div_small:
        sta itmp
        ldx #7
        lda #0
@b:     ldy #8
:       asl ia,x
        rol a
        cmp itmp
        bcc :+
        sbc itmp
        inc ia,x
:       dey
        bne :--
        dex
        bpl @b
        rts

; ---------------------------------------------------------------------------
; + - * / and RMD

i_add:  lda #1
        .byte $2C
i_sub:  lda #2
        .byte $2C
i_mul:  lda #3
        .byte $2C
i_div:  lda #4
        sta aop
        jsr binop
        jsr iop
        jmp iset2
a_rmd:  jsr chk_int
        jsr binop
        jsr idivm
        jsr rmd_a
        jmp iset2

; i_sto_op: STO + - * / in INTEGER: R = R op X
i_sto_op:
        ldy #7
:       lda (zq),y
        sta ia,y
        lda SX,y
        sta ib,y
        dey
        bpl :-
        jsr iop
        jsr mask_a
        ldy #7
:       lda ia,y
        sta (zq),y
        dey
        bpl :-
        jmp lift_on
; i_rcl_op: RCL + - * /: X = X op R
i_rcl_op:
        ldy #7
:       lda SX,y
        sta ia,y
        lda (zq),y
        sta ib,y
        dey
        bpl :-
        jsr iop
        jmp iset1

; iop: ia = ia op ib, op aop (1 + 2 - 3 * 4 /), the flags set
iop:    jsr mask_a
        jsr mask_b
        lda aop
        cmp #3
        bcc @as
        bne :+
        jmp imul_op
:       jsr idivm
        jmp quot_a
@as:    jsr sign_a              ; + -: the signs before
        sta isa
        jsr sign_b
        sta isb
        lda aop
        cmp #2
        beq @sub
        clc                     ; ia + ib
        ldx #0
:       lda ia,x
        adc ib,x
        sta ia,x
        inx
        txa
        eor #8
        bne :-
        jsr carry_w             ; carry: out of the word
        php
        lda cmode               ; 1's: the carry added back in
        cmp #CM_1S
        bne @c
        plp
        php
        bcc @c
        jsr inc_a
@c:     jsr mask_a
        plp
        jsr set_c
        lda isa                 ; out of range: the same signs, another
        eor isb                 ;  sign out
        bne @ok
        beq @sgn
@sub:   lda cmode
        cmp #CM_1S
        beq @s1
        sec                     ; ia - ib, a borrow: C
        ldx #0
:       lda ia,x
        sbc ib,x
        sta ia,x
        inx
        txa
        eor #8
        bne :-
        jsr mask_a
        php
        pla
        eor #1                  ; (carry clear: a borrow)
        lsr a
        jsr set_c
        jmp @sg
@s1:    ldx #7                  ; 1's: ia + NOT ib, the carry back in
:       lda ib,x
        eor #$FF
        sta ib,x
        dex
        bpl :-
        jsr mask_b
        clc
        ldx #0
:       lda ia,x
        adc ib,x
        sta ia,x
        inx
        txa
        eor #8
        bne :-
        jsr carry_w
        php
        bcc :+
        jsr inc_a
:       jsr mask_a
        plp                     ; (no carry: a borrow)
        php
        pla
        eor #1
        lsr a
        jsr set_c
@sg:    lda isa                 ; out of range: other signs in, the
        eor isb                 ;  result's not the first's
        beq @ok
@sgn:   lda cmode
        cmp #CM_UNS
        beq @ok
        jsr sign_a              ; (0 or wbit, as isa)
        eor isa
        beq @ok
        jmp set_g
@ok:    jmp clr_g

; carry_w: carry = the bit just above the word in ia (wsize 64: the
; carry as it is)
carry_w:
        php
        lda wsize
        cmp #64
        bne :+
        plp                     ; (64: the add's own carry)
        rts
:       plp
        ldx cbyte
        lda ia,x
        and cbit
        cmp #1                  ; carry set when it is there
        rts

inc_a:  ldx #0
:       inc ia,x
        bne :+
        inx
        cpx #8
        bne :-
:       rts

; imul_op: ia * ib, the low word; out of range: G
imul_op:
        jsr mul_mag
        jsr hi_zero             ; anything above the word (and, signed,
        bne @g                  ;  in the sign bit): out of range
        lda cmode
        cmp #CM_UNS
        beq @ok
        jsr sign_c
        beq @ok
        lda isgn                ; -2^(w-1): fits in 2's
        beq @g
        lda cmode
        bne @g
        jsr low_pow
        bne @g
@ok:    jsr clr_g
        jmp @s
@g:     jsr set_g
@s:     ldx #7
:       lda ic,x
        sta ia,x
        dex
        bpl :-
        lda isgn
        beq :+
        jsr ineg
:       jmp mask_a

; mul_mag: isgn, the sizes, their product in ic (16 bytes)
mul_mag:
        lda #0
        sta isgn
        jsr mag_a
        jsr mag_b
        ldx #15
        lda #0
:       sta ic,x
        dex
        bpl :-
        ldx #7
:       lda ia,x
        sta ic,x
        dex
        bpl :-
        ldy #64                 ; shift-add: ic = (high: 0, low: ia)
@b:     lda ic                  ; bit 0 of the low half: + ib to the
        lsr a                   ;  high half
        bcc @sh
        clc
        ldx #0
:       lda ic+8,x
        adc ib,x
        sta ic+8,x
        inx
        txa
        eor #8
        bne :-
@sh:    ldx #15                 ; (the carry in at the top)
:       ror ic,x
        dex
        bpl :-
        dey
        bne @b
        rts

; hi_zero: Z set when ic has nothing at or above bit wsize
hi_zero:
        lda wsize
        sta icnt
        ldx #15
:       lda ic,x                ; whole bytes above
        sta itmp
        txa
        asl a
        asl a
        asl a                   ; (the byte's first bit)
        cmp icnt
        bcc @part
        lda itmp
        bne @r
        dex
        bpl :-
@r:     rts
@part:  lda wmask,x             ; the byte with the word's end (x < 8)
        eor #$FF
        and itmp
        rts

; sign_c: Z clear when ic's bit wsize-1 is set
sign_c: ldx wbyte
        lda ic,x
        and wbit
        rts
; low_pow: Z set when ic's low word is exactly the sign bit
low_pow:
        ldx #7
:       lda ic,x
        cpx wbyte
        bne :+
        eor wbit
:       cmp #0
        bne @r
        dex
        bpl :--
@r:     rts

; idivm: ia / ib: the quotient's size in ic (low 8), the remainder's in
; ir; isgn the quotient's sign, isa the dividend's; ERROR 0 for / 0
idivm:  lda #0
        sta isgn
        jsr mag_a
        lda isgn
        sta isa
        jsr mag_b
        ldx #7
        lda #0
:       ora ib,x
        dex
        bpl :-
        cmp #0
        bne :+
        jmp err0
:       ldx #15
        lda #0
:       sta ic,x
        dex
        bpl :-
        ldx #7                  ; (the dividend in the high half: taken
:       lda ia,x                ;  from the top)
        sta ic+8,x
        dex
        bpl :-
        lda #64
        jmp udiv

; udiv: ic (A bits, from its top: 64 or 128) / ib: the quotient in ic, the
; remainder in ir (shift and subtract)
udiv:   sta icnt
        ldx #8
        lda #0
:       sta ir,x
        dex
        bpl :-
@b:     clc                     ; ic << 1, its top into ir
        rol16 ic
        rol8 ir
        rol ir+8
        ldx #0                  ; ir >= ib: take it, bit 0 set
        sec
:       lda ir,x
        sbc ib,x
        sta itq,x
        inx
        txa
        eor #8
        bne :-
        lda ir+8
        sbc #0
        bcc @n
        sta ir+8
        ldx #7
:       lda itq,x
        sta ir,x
        dex
        bpl :-
        inc ic
@n:     dec icnt
        bne @b
        rts

; quot_a: ia = the quotient, signed; the carry: a remainder; G: out of
; range (2's: -2^(w-1) / -1)
quot_a: jsr rem_c
        jsr hi_zero
        bne @g
        lda cmode
        cmp #CM_UNS
        beq @ok
        jsr sign_c
        beq @ok
        lda isgn
        beq @g
        lda cmode
        bne @g
        jsr low_pow
        beq @ok
@g:     jsr set_g
        jmp @s
@ok:    jsr clr_g
@s:     ldx #7
:       lda ic,x
        sta ia,x
        dex
        bpl :-
        lda isgn
        beq :+
        jsr ineg
:       jmp mask_a
; rem_c: the carry flag: set when the remainder is not 0
rem_c:  lda #0
        ldx #7
:       ora ir,x
        dex
        bpl :-
        cmp #1
        jmp set_c
; rmd_a: ia = the remainder, the dividend's sign
rmd_a:  ldx #7
:       lda ir,x
        sta ia,x
        dex
        bpl :-
        lda isa
        beq :+
        jsr ineg
:       jmp mask_a

; ---------------------------------------------------------------------------
; Functions of X: CHS ABS SQR, NOT, #B, the shifts and rotates

i_chs:  lda #0
        sta ent
        jsr x_a
        jsr sign_a
        sta isa
        jsr ineg
        lda cmode               ; 2's: -(-2^(w-1)) is out of range
        bne :+
        lda isa
        beq :+
        jsr sign_a
        beq :+
        jsr set_g
:       jsr st_x
        jmp lift_on
x_a:    lda #0
        jsr ld_ia
        jmp mask_a

i_abs:  jsr x_a
        lda #0
        sta isgn
        jsr mag_a
        jmp iset1

; i_sqrt: the integer root; the carry: a remainder
i_sqrt: jsr x_a
        lda cmode
        cmp #CM_UNS
        beq :+
        jsr sign_a
        beq :+
        jmp err0
:       ldx #7                  ; ib = the number, ic = the root, ir = bit
        lda #0
:       sta ic,x
        sta ir,x
        lda ia,x
        sta ib,x
        lda #0
        dex
        bpl :-
        lda #$40
        sta ir+7                ; (4^31)
@b:     clc                     ; itq = root + bit
        ldx #0
:       lda ic,x
        adc ir,x
        sta itq,x
        inx
        txa
        eor #8
        bne :-
        sec                     ; number >= itq: number -= itq,
        ldx #0                  ;  root = root / 2 + bit; else root / 2
:       lda ib,x
        sbc itq,x
        sta itq+8,x
        inx
        txa
        eor #8
        bne :-
        php
        jsr ic_half
        plp
        bcc @n
        ldx #7
:       lda itq+8,x
        sta ib,x
        dex
        bpl :-
        clc
        ldx #0
:       lda ic,x
        adc ir,x
        sta ic,x
        inx
        txa
        eor #8
        bne :-
@n:     lsr ir+7                ; bit / 4
        ldx #6
:       ror ir,x
        dex
        bpl :-
        lsr ir+7
        ldx #6
:       ror ir,x
        dex
        bpl :-
        lda #0
        ldx #7
:       ora ir,x
        dex
        bpl :-
        cmp #0
        bne @b
        lda #0                  ; the carry: something left
        ldx #7
:       ora ib,x
        dex
        bpl :-
        cmp #1
        jsr set_c
        ldx #7
:       lda ic,x
        sta ia,x
        dex
        bpl :-
        jmp iset1
ic_half:
        lsr ic+7
        ldx #6
:       ror ic,x
        dex
        bpl :-
        rts

a_not:  jsr chk_int
        jsr x_a
        jsr not_a
        jmp iset1

a_nb:   jsr chk_int             ; #B: the bits set
        jsr x_a
        lda #0
        sta icnt
        ldx #7
@b:     lda ia,x
:       asl a
        bcc :+
        inc icnt
:       cmp #0
        bne :--
        dex
        bpl @b
        jsr zero8
        lda icnt
        sta ia
        jmp iset1
zero8:  lda #0
        ldx #7
:       sta ia,x
        dex
        bpl :-
        rts

; the shifts: SL SR ASR, RL RR RLC RRC (once), RLn RRn RLCn RRCn (Y, X
; times)
a_sl:   jsr chk_int
        jsr x_a
        jsr sh_l
        jmp iset1
a_sr:   jsr chk_int
        jsr x_a
        jsr sh_r
        jmp iset1
a_asr:  jsr chk_int
        jsr x_a
        jsr sign_a
        sta isa
        jsr sh_r
        lda isa
        beq :+
        ldx wbyte
        lda ia,x
        ora wbit
        sta ia,x
:       jmp iset1
a_rl:   jsr chk_int
        jsr x_a
        jsr ro_l
        jmp iset1
a_rr:   jsr chk_int
        jsr x_a
        jsr ro_r
        jmp iset1
a_rlc:  jsr chk_int
        jsr x_a
        jsr rc_l
        jmp iset1
a_rrc:  jsr chk_int
        jsr x_a
        jsr rc_r
        jmp iset1

a_rln:  lda #<ro_l
        ldy #>ro_l
        bne rot_n
a_rrn:  lda #<ro_r
        ldy #>ro_r
        bne rot_n
a_rlcn: lda #<rc_l
        ldy #>rc_l
        bne rot_n
a_rrcn: lda #<rc_r
        ldy #>rc_r
rot_n:  sta jv
        sty jv+1
        jsr chk_int
        lda wsize               ; the count: 0 - wsize
        jsr cnt_x
        lda #SLOT
        jsr ld_ia
        jsr mask_a
@n:     lda icnt
        beq :+
        jsr @go
        dec icnt
        jmp @n
:       jmp iset2
@go:    jmp (jv)

; sh_l: ia << 1 in the word, the top bit into C
sh_l:   jsr sign_a
        cmp #1
        php
        clc
        rol8 ia
        jsr mask_a
        plp
        jmp set_c
; sh_r: ia >> 1, bit 0 into C
sh_r:   lsr ia+7
        ldx #6
:       ror ia,x
        dex
        bpl :-
        jmp set_c
; ro_l: rotated left, the top bit into bit 0 and C
ro_l:   jsr sign_a
        cmp #1
        php
        jsr sh_l
        plp
        bcc :+
        inc ia                  ; (bit 0 was 0)
:       rts
; ro_r: rotated right, bit 0 into the top and C
ro_r:   jsr sh_r
        bcc :+
        ldx wbyte
        lda ia,x
        ora wbit
        sta ia,x
:       rts
; rc_l: through the carry: C into bit 0, the top into C
rc_l:   jsr get_c
        php
        jsr sh_l
        plp
        bcc :+
        inc ia
:       rts
; rc_r: C into the top, bit 0 into C
rc_r:   jsr get_c
        php
        jsr sh_r
        plp
        bcc :+
        ldx wbyte
        lda ia,x
        ora wbit
        sta ia,x
:       rts

; MASKL, MASKR: X bits set, on the left or the right of the word
a_maskr:
        jsr chk_int
        lda wsize
        jsr cnt_x
        jsr mask_n
        jmp iset1
a_maskl:
        jsr chk_int
        lda wsize
        jsr cnt_x
        jsr mask_n              ; n on the right, shifted to the left
        lda wsize
        sec
        sbc icnt
        sta icnt
:       lda icnt
        beq :+
        clc
        rol8 ia
        dec icnt
        jmp :-
:       jmp iset1
mask_n: jsr zero8               ; ia = icnt bits on the right
        ldx icnt
        beq @r
:       sec
        rol8 ia
        dex
        bne :-
@r:     rts

; SB CB B?: the bit X of Y set, cleared, tested (the stack drops)
a_sb:   jsr bit_yx
        ora ia,x
        sta ia,x
        jmp iset2
a_cb:   jsr bit_yx
        eor #$FF
        and ia,x
        sta ia,x
        jmp iset2
a_bq:   jsr bit_yx
        and ia,x
        php
        jsr iset2
        lda #<txt_true
        ldy #>txt_true
        plp
        bne :+
        lda #<txt_false
        ldy #>txt_false
:       jmp msg
; bit_yx: ia = Y; X the byte, A the mask of bit X (0 - wsize-1)
bit_yx: jsr chk_int
        lda wsize
        sec
        sbc #1
        jsr cnt_x
        lda #SLOT
        jsr ld_ia
        jsr mask_a
        lda icnt
        jmp bit_at

; LJ: X shifted left until its top bit is set: Y that, X the count
a_lj:   jsr chk_int
        jsr x_a
        lda #0
        sta icnt
        jsr zero_a
        beq @d
:       jsr sign_a
        bne @d
        clc
        rol8 ia
        inc icnt
        jmp :-
@d:     jsr save_lx
        jsr st_x
        jsr push
        jsr zero8
        lda icnt
        sta ia
        jsr st_x
        jmp lift_on

; AND OR XOR
a_and:  ldy #0
        .byte $2C
a_or:   ldy #1
        .byte $2C
a_xor:  ldy #2
        sty itmp
        jsr chk_int
        jsr binop
        ldx #7
@b:     lda ia,x
        ldy itmp
        beq @and
        dey
        beq @or
        eor ib,x
        jmp @s
@and:   and ib,x
        jmp @s
@or:    ora ib,x
@s:     sta ia,x
        dex
        bpl @b
        jmp iset2

; ---------------------------------------------------------------------------
; The double ones: DBL* (Y * X: the low word in Y, the high in X), DBL/
; and DBLR (Y and Z: Y the high word, Z the low; / X: the quotient, the
; remainder in X, the stack drops twice)

a_dblm: jsr chk_int
        jsr binop
        jsr mul_mag
        lda isgn
        beq :+
        jsr ic_neg              ; (the 2w bits signed)
:       jsr save_lx
        ldx #7                  ; Y = the low word
:       lda ic,x
        sta ia,x
        dex
        bpl :-
        jsr mask_a
        ldx #7
:       lda ia,x
        sta SY,x
        dex
        bpl :-
        jsr ic_shw              ; X = the high word
        ldx #7
:       lda ic,x
        sta ia,x
        dex
        bpl :-
        jsr st_x
        jmp lift_on

; ic_neg: ic = -ic (1's: NOT ic), 128 bits
ic_neg: lda cmode
        cmp #CM_1S
        bne :+
        ldx #15
@n:     lda ic,x
        eor #$FF
        sta ic,x
        dex
        bpl @n
        rts
:       sec
        ldx #0
:       lda #0
        sbc ic,x
        sta ic,x
        inx
        txa
        eor #16
        bne :-
        rts
; ic_shw: ic >> wsize
ic_shw: lda wsize
        sta icnt
:       lsr ic+15
        ldx #14
@r:     ror ic,x
        dex
        bpl @r
        dec icnt
        bne :-
        rts
; ic_mask2: ic within 2 * wsize bits
ic_mask2:
        lda wsize
        asl a
        tay
        lsr a
        lsr a
        lsr a
        tax                     ; the byte, its bits
        tya
        and #7
        tay
        lda ic,x
        and lowbits,y
        sta ic,x
:       inx
        cpx #16
        bcs :+
        lda #0
        sta ic,x
        beq :-
:       rts

a_dbld: lda #1
        .byte $2C
a_dblr: lda #0
        sta itmp2               ; 1: the quotient, 0: the remainder
        jsr chk_int
        lda #0
        jsr ld_ib
        jsr mask_b
        lda #0
        sta isgn
        jsr mag_b
        ldx #7                  ; ib: 0: ERROR 0
        lda #0
:       ora ib,x
        dex
        bpl :-
        cmp #0
        bne :+
        jmp err0
:       ldx #15                 ; ic = Y << w | Z
        lda #0
:       sta ic,x
        dex
        bpl :-
        ldx #7
:       lda SY,x
        and wmask,x
        sta ic,x
        dex
        bpl :-
        lda wsize
        sta icnt
@sh:    clc
        rol16 ic
        dec icnt
        bne @sh
        ldx #7
:       lda SZ,x
        and wmask,x
        ora ic,x
        sta ic,x
        dex
        bpl :-
        lda #0                  ; the dividend's sign: Y's
        sta isa
        lda cmode
        cmp #CM_UNS
        beq @div
        ldx wbyte
        lda SY,x
        and wbit
        beq @div
        jsr ic_neg
        jsr ic_mask2
        lda #1
        sta isa
        lda isgn
        eor #1
        sta isgn
@div:   lda #128
        jsr udiv
        jsr hi_zero             ; the quotient must fit the word
        beq :+
        jmp err0
:       lda cmode               ; (signed: under the sign bit too)
        cmp #CM_UNS
        beq :+
        jsr sign_c
        beq :+
        jmp err0
:       jsr rem_c
        jsr save_lx
        lda itmp2
        beq @rm
        ldx #7
:       lda ic,x
        sta ia,x
        dex
        bpl :-
        lda isgn
        beq @x
        jsr ineg
        jmp @x
@rm:    jsr rmd_a
@x:     jsr st_x
        jsr drop
        jsr drop
        jmp lift_on

; ---------------------------------------------------------------------------
; The modes: WSIZE, 2's 1's UNS, HEX DEC OCT BIN, FLOAT

a_wsize:
        jsr chk_int
        lda #64                 ; X: 1-64, 0 is 64
        jsr cnt_x
        cmp #0
        bne :+
        lda #64
:       sta wsize
        jsr save_lx
        ldx #7                  ; (the stack drops: X = Y)
:       lda SY,x
        sta SX,x
        dex
        bpl :-
        jsr drop
        jsr int_setws
        jmp lift_on

a_twos: lda #CM_2S
        .byte $2C
a_ones: lda #CM_1S
        .byte $2C
a_uns:  lda #CM_UNS
        sta itmp
        jsr chk_int
        lda itmp
        sta cmode
        rts

a_hex:  lda #0
        .byte $2C
a_decm: lda #1
        .byte $2C
a_oct:  lda #2
        .byte $2C
a_bin:  lda #3
        sta ibase
a_intg: lda imode               ; to INTEGER (from FLOAT: the stack's
        bne @r                  ;  numbers made integers)
        jsr end_entry
        jsr to_int
        lda #1
        sta imode
        jsr int_setws
        jmp new_pad
@r:     rts

a_flt:  lda imode
        beq @r
        jsr end_entry
        jsr to_flt
        lda #0
        sta imode
        jmp new_pad
@r:     rts

; a_mode: F7: FLOAT and INTEGER in turn
a_mode: lda imode
        beq a_intg
        bne a_flt

; new_pad: the other keypad, the screen again
new_pad:
        lda #0
        sta ent
        sta hyp
        jsr kp_load
        lda #$FF
        sta kp_shift
        jsr lift_on
        jmp draw_screen

; chk_int: an INTEGER function in FLOAT: ERROR 0
chk_int:
        lda imode
        bne :+
        jmp err0
:       rts

; to_int: the stack (X Y Z T, LAST X) from floating point to integers
; (towards 0; the bits above 64 lost)
to_int: lda #4*SLOT
@s:     sta isl
        clc
        adc #<stk
        pha
        lda #>stk
        adc #0
        tay
        pla
        jsr MOVFM
        jsr zero8
        lda FACEXP              ; under 1: 0
        sec
        sbc #129
        bcc @st
        sta icnt                ; the integer bits - 1 (0-126)
        lda FACHO+3
        sta ia
        lda FACHO+2
        sta ia+1
        lda FACHO+1
        sta ia+2
        lda FACHO
        sta ia+3                ; (m: 1.xxx, 32 bits: the point after bit 31)
        lda icnt
        cmp #31
        bcs @up
@dn:    lsr ia+3                ; 31 - n to the right
        ror ia+2
        ror ia+1
        ror ia
        inc icnt
        lda icnt
        cmp #31
        bne @dn
        beq @sg
@up:    lda icnt
        cmp #31
        beq @sg
        clc
        rol8 ia
        dec icnt
        jmp @up
@sg:    lda FACSGN
        bpl @st
        jsr ineg
@st:    jsr mask_a
        lda isl
        tax
        ldy #0
:       lda ia,y
        sta stk,x
        inx
        iny
        cpy #8
        bne :-
        lda isl
        sec
        sbc #SLOT
        bcc :+
        jmp @s
:       rts

; to_flt: the stack from integers (as the complement mode reads them)
; to floating point
to_flt: lda #4*SLOT
@s:     sta isl
        jsr ld_ia
        jsr mask_a
        lda #0
        sta isgn
        jsr mag_a
        lda #0
        sta FACEXP
        ldx #7
@b:     stx ibx
        jsr fac256              ; FAC * 256 + the byte
        ldx ibx
        dex
        bpl @b
        lda isgn
        beq :+
        jsr NEGOP
:       lda isl
        clc
        adc #<stk
        tax
        lda #>stk
        adc #0
        tay
        jsr MOVMF
        ldx isl
        lda #0
        sta stk+5,x
        sta stk+6,x
        sta stk+7,x
        lda isl
        sec
        sbc #SLOT
        bcs @s
        rts
fac256: fmul c_256
        fst tf1
        ldx ibx
        ldy ia,x
        jsr SNGFLT
        fadd tf1
        rts

; ---------------------------------------------------------------------------
; The display: an integer slot as text in obuf (HEX OCT BIN: the word's
; bits, no leading 0s; DEC: signed as the complement mode reads it)

fmt_int:
        jsr ld_ia
        jsr mask_a
        lda #0
        sta olen
        lda ibase
        cmp #1
        bne :+
        jmp @dec
:       tax
        lda base_bits,x         ; bits a digit: 4, 3, 1
        sta itmp
        lda wsize               ; the digits: wsize / bits, up
        sta icnt
        lda #0
        sta idig
:       inc idig
        lda icnt
        sec
        sbc itmp
        sta icnt
        beq :+
        bcs :-
:       lda #0                  ; from the top digit: (idig - 1) * bits
        sta ilead
@d:     dec idig
        bmi @end
        lda idig                ; the digit at bit idig * bits
        ldx itmp
        jsr mul_tiny
        sta icnt
        lda #0
        sta idv
        ldx itmp
@g:     stx ibx                 ; its bits, high first
        lda icnt
        clc
        adc ibx
        sec
        sbc #1
        cmp wsize
        bcs @z                  ; (past the word: 0)
        jsr bit_at
        and ia,x
        cmp #1                  ; (carry: the bit)
        bcs :+
@z:     clc
:       rol idv
        ldx ibx
        dex
        bne @g
        lda idv
        bne :+
        ldx ilead               ; a leading 0: not shown (but the last)
        bne :+
        ldx idig
        bne @d
:       inc ilead
        tax
        lda hexd,x
        jsr out
        jmp @d
@end:   rts
@dec:   lda #0
        sta isgn
        lda cmode               ; 1's: a negative is its complement
        cmp #CM_1S              ;  (-0 too)
        bne @m2
        jsr sign_a
        beq @pr
        jsr not_a
        jsr mask_a
        inc isgn
        jmp @pr
@m2:    jsr mag_a
@pr:    lda isgn
        beq :+
        lda #'-'
        jsr out
:       lda #0                  ; the digits, low first, then turned
        sta ibx
@dv:    lda #10
        jsr div_small
        ora #'0'
        ldx ibx
        sta dgi,x
        inc ibx
        jsr zero_a
        bne @dv
@o:     dec ibx
        ldx ibx
        lda dgi,x
        jsr out
        lda ibx
        bne @o
        rts
base_bits: .byte 4, 0, 3, 1
hexd:   .byte "0123456789ABCDEF"

; mul_tiny: A = A * X (small)
mul_tiny:
        sta itmp2
        lda #0
        cpx #0
        beq @r
:       clc
        adc itmp2
        dex
        bne :-
@r:     rts

txt_true:  .byte "TRUE", 0
txt_false: .byte "FALSE", 0

        .segment "BSS"
ia:     .res 8                  ; the work: ia op ib -> ia
ib:     .res 8
ic:     .res 16                 ; a product, a dividend, a quotient
ir:     .res 9                  ; a remainder
itq:    .res 16                 ; (scratch)
wmask:  .res 8                  ; the word's bits
wbyte:  .res 1                  ; the sign bit: its byte, its mask
wbit:   .res 1
cbyte:  .res 1                  ; the bit above the word
cbit:   .res 1
isgn:   .res 1
isa:    .res 1
isb:    .res 1
icnt:   .res 1
itmp:   .res 1
itmp2:  .res 1
icy:    .res 1
imul:   .res 2
isl:    .res 1
ibx:    .res 1
idig:   .res 1
idv:    .res 1
ilead:  .res 1
dgi:    .res 20
        .segment "HICODE"
