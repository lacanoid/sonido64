; CBASIC's runtime, a trial (docs/languages/CBASIC.md, Numbers): is it fast enough?
; A number is 5 bytes. Byte 0 = 0: bytes 1-2 are a signed 16-bit integer
; (low, high); else BASIC's own floating point. The accumulator: AT = 0, the
; integer in AL/AH; else the number is in BASIC's FAC.
; FASTDIV = 1: INT(X/Y) of integers without floating point, and addresses
; (POKE 55296+A) added as 16 bits. 0: the design as first written.

.ifndef C128
AT      = $3B                   ; zero page the BASIC ROM's arithmetic does
AL      = $3C                   ; not write (rom.inc); $3B-$46 are the
AH      = $3D                   ; interpreter's, which is not running
P       = $3E                   ; the operand's address
AD      = $40                   ; an address kept (POKE, an array's element)
M       = $42
SG      = $44
FSP     = $45                   ; the FOR stack's top
T       = $46
.endif
N       = $FB
R       = $FD
.ifndef C128
FACMO   = $64                   ; an integer's bytes after QINT
FACLO   = $65
BITS    = $68
.endif
FDEPTH  = 24

.macro  LDV v                   ; accumulator = v
        lda #<(v)
        ldy #>(v)
        jsr rt_ld
.endmacro
.macro  STV v
        lda #<(v)
        ldy #>(v)
        jsr rt_st
.endmacro
.macro  OP routine, v           ; accumulator = accumulator op v
        lda #<(v)
        ldy #>(v)
        jsr routine
.endmacro
.macro  INTK n                  ; a constant, an integer
        .byte 0, <(n), >(n), 0, 0
.endmacro
.macro  VAR name
name:   .res 5
.endmacro

rt_init:
.ifdef C128
        jsr b7new
.endif
        jsr noch
        lda #0
        sta BITS
        jmp rtstr

rt_ld:  sta P
        sty P+1
rt_ldp: ldy #0
        lda (P),y
        sta AT
        bne @f
        iny
        lda (P),y
        sta AL
        iny
        lda (P),y
        sta AH
        rts
@f:     lda P
        ldy P+1
        jmp MOVFM

rt_st:  sta P
        sty P+1
rt_stp: ldy #0
        lda AT
        bne @f
        sta (P),y
        iny
        lda AL
        sta (P),y
        iny
        lda AH
        sta (P),y
        rts
@f:     ldx P
        ldy P+1
        jsr MOVMF
        ldy #0
        lda (P),y
        bne @x                  ; a floating 0: the integer 0 (its other
        iny                     ; bytes may be anything)
        sta (P),y
        iny
        sta (P),y
@x:     rts

tofac:  lda AT                  ; the accumulator to FAC
        bne @x
        ldy AL
        lda AH
        jsr GIVAYF
        lda #$FF
        sta AT
@x:     rts

; the left number to tf1, the right one to FAC: as BASIC does it
twofac: jsr tofac
        ldx #<tf1
        ldy #>tf1
        jsr MOVMF
        ldy #0
        lda (P),y
        bne @f
        iny
        lda (P),y
        tax
        iny
        lda (P),y
        pha
        txa
        tay
        pla
        jmp GIVAYF
@f:     lda P
        ldy P+1
        jmp MOVFM

rt_add: sta P
        sty P+1
        ldy #0
        lda (P),y
        ora AT
        bne addf
        iny
        clc
        lda AL
        adc (P),y
        tax
        iny
        lda AH
        adc (P),y
        bvs addf
        stx AL
        sta AH
        rts
addf:   jsr twofac
        lda #<tf1
        ldy #>tf1
        jmp FADD

rt_sub: sta P
        sty P+1
        ldy #0
        lda (P),y
        ora AT
        bne subf
        iny
        sec
        lda AL
        sbc (P),y
        tax
        iny
        lda AH
        sbc (P),y
        bvs subf
        stx AL
        sta AH
        rts
subf:   jsr twofac
        lda #<tf1
        ldy #>tf1
        jmp FSUB

; the two integers' sizes to M and N, SG bit 7: the signs differ
sizes:  iny
        lda (P),y
        sta N
        iny
        lda (P),y
        sta N+1
        eor AH
        sta SG
        lda N+1
        bpl @1
        sec
        lda #0
        sbc N
        sta N
        lda #0
        sbc N+1
        sta N+1
@1:     lda AL
        sta M
        lda AH
        sta M+1
        bpl @2
        sec
        lda #0
        sbc M
        sta M
        lda #0
        sbc M+1
        sta M+1
@2:     lda #0
        sta R
        sta R+1
        rts

rt_mul: sta P
        sty P+1
        ldy #0
        lda (P),y
        ora AT
        bne mulf
        jsr sizes
        lda M+1                 ; the smaller one counts the turns
        cmp N+1
        bne @c
        lda M
        cmp N
@c:     bcc @l
        ldx M
        ldy N
        sty M
        stx N
        ldx M+1
        ldy N+1
        sty M+1
        stx N+1
@l:     lsr M+1
        ror M
        bcc @n
        clc
        lda R
        adc N
        sta R
        lda R+1
        adc N+1
        bcs mulf
        sta R+1
@n:     lda M
        ora M+1
        beq muld
        asl N
        rol N+1
        bcc @l
mulf:   jsr twofac
        lda #<tf1
        ldy #>tf1
        jmp FMULT
muld:   lda R+1
        bmi mulf
signed: bit SG                  ; R with the sign to the accumulator
        bmi @m
        sta AH
        lda R
        sta AL
        rts
@m:     sec
        lda #0
        sbc R
        sta AL
        lda #0
        sbc R+1
        sta AH
        rts

rt_div: sta P
        sty P+1
divf:   jsr twofac
        lda FACEXP              ; (?DIVISION BY ZERO is FDIV's)
        lda #<tf1
        ldy #>tf1
        jmp FDIV

rt_int: lda AT
        beq @x
        lda FACEXP
        cmp #$90
        bcs @big
        jsr QINT                ; (the floor)
        lda FACLO
        sta AL
        lda FACMO
        sta AH
        lda #0
        sta AT
@x:     rts
@big:   jmp INT

; INT(accumulator / v)
rt_idiv:
        sta P
        sty P+1
        ldy #0
        lda (P),y
        ora AT
        bne @f
        jsr sizes
        lda N
        ora N+1
        bne @go
@f:     jsr divf
        jmp rt_int
@go:    ldx #16
        lda M+1
        bne @l
        ldx M                   ; under 256: 8 turns
        stx M+1
        sta M
        ldx #8
@l:     asl M
        rol M+1
        rol R
        rol R+1
        sec
        lda R
        sbc N
        tay
        lda R+1
        sbc N+1
        bcc @n
        sta R+1
        sty R
        inc M
@n:     dex
        bne @l
        lda R
        ora R+1
        beq @e
        bit SG
        bpl @e
        inc M                   ; below 0: the floor
        bne @e
        inc M+1
@e:     lda M+1
        bmi @f                  ; -32768/-1, or /1
        sta R+1
        lda M
        sta R
        lda R+1
        jmp signed

; accumulator against v: A and the flags 0, 1 (greater), $FF (less)
rt_cmp: sta P
        sty P+1
        ldy #0
        lda (P),y
        ora AT
        bne @f
        ldy #2
        lda AH
        cmp (P),y
        bne @s
        dey
        lda AL
        cmp (P),y
        beq @0
        lda #1
        bcs @x
        lda #$FF
@x:     rts
@0:     lda #0
        rts
@s:     sec
        sbc (P),y
        bvc @v
        eor #$80
@v:     bmi @l
        lda #1
        rts
@l:     lda #$FF
        rts
@f:     jsr twofac              ; FAC = v, tf1 the accumulator
        lda #<tf1
        ldy #>tf1
        jsr FCOMP
        eor #$FF                ; turned round: 0 1 $FF -> 0 $FF 1
        clc
        adc #1
        cmp #0
        rts

; the address in the accumulator to AD, 0-65535
rt_adr: lda AT
        bne @f
        lda AL
        sta AD
        lda AH
        sta AD+1
        rts
@f:     lda FACSGN
        bmi iqerr
        lda FACEXP
        cmp #$91
        bcs iqerr
        jsr QINT
        lda FACLO
        sta AD
        lda FACMO
        sta AD+1
        rts
iqerr:  ldx #14                 ; ?ILLEGAL QUANTITY
        jmp (IERROR)

; the address k (A, Y) + accumulator to AD
rt_adrk:
        ldx AT
        bne @f
        clc
        adc AL
        sta AD
        tya
        adc AH
        sta AD+1
        lda AH                  ; over 65535 or under 0?
        bmi @m
        bcs @e
        rts
@m:     bcc @e
        rts
@f:     sta T                   ; (a fraction or a big number: seldom)
        sty AD+1
        jsr tofac
        ldx #<tf1
        ldy #>tf1
        jsr MOVMF
        lda #0
        ldy T
        jsr GIVAYF              ; the low byte, then 256 * the high one
        lda #<tf1
        ldy #>tf1
        jsr FADD
        ldx #<tf1
        ldy #>tf1
        jsr MOVMF
        lda #0
        ldy AD+1
        jsr GIVAYF
        lda FACEXP
        beq @0
        clc
        adc #8
        sta FACEXP
@0:     lda #<tf1
        ldy #>tf1
        jsr FADD
        jmp rt_adr
@e:     jmp iqerr

; the accumulator as a byte in A, 0-255
rt_byte:
        lda AT
        beq @i
        jsr rt_int
        lda AT
        bne @e
@i:     lda AH
        bne @e
        lda AL
        rts
@e:     jmp iqerr

; the element of a number array: A/Y its head (the count, then 5 bytes
; each), the index the accumulator; its address to P and A/Y
rt_idx: sta P
        sty P+1
        lda AT
        beq @i
        jsr rt_int
        lda AT
        bne @e
@i:     ldy #0
        lda AL
        cmp (P),y
        iny
        lda AH
        sbc (P),y
        bcs @e
        lda AL                  ; * 5 + 2
        sta N
        lda AH
        asl N
        rol a
        asl N
        rol a
        sta N+1
        clc
        lda N
        adc AL
        sta N
        lda N+1
        adc AH
        sta N+1
        lda P
        adc #2
        bcc @1
        inc P+1
        clc
@1:     adc N
        sta P
        lda P+1
        adc N+1
        sta P+1
        tay
        lda P
        rts
@e:     ldx #18                 ; ?BAD SUBSCRIPT
        jmp (IERROR)

; REM ** DL: before an empty loop's NEXT, NEXT I: BASIC's time for one turn
rt_dlv: ldx #199
        .byte $2C
rt_dl:  ldx #160
        ldy FSP
        lda f_kind,y
        beq @l
        ldx #14                 ; (a fraction: most of it goes in adding)
@l:     dex
        bne @l
        .assert >(*) = >(@l), error, "DL: a page boundary"
        rts
; FOR: the variable at A/Y set already, the limit in f_lim, the step in the
; accumulator; the loop starts behind the call
rt_for: sta P
        sty P+1
        ldx FSP                 ; the same variable's loop again: from there
@s:     beq @new
        lda f_kind,x
        bmi @new                ; a GOSUB's mark
        lda f_vl,x
        cmp P
        bne @d
        lda f_vh,x
        cmp P+1
        beq @at
@d:     dex
        jmp @s
@new:   ldx FSP
        cpx #FDEPTH
        bcs fsfull
        inx
@at:    stx FSP
        lda P
        sta f_vl,x
        lda P+1
        sta f_vh,x
        lda AT
        ora f_lim
        sta f_kind,x
        beq @i
        jmp rt_forf
@i:        lda AL
        sta f_sl,x
        lda AH
        sta f_sh,x
        lda f_lim+1
        sta f_ll,x
        lda f_lim+2
        sta f_lh,x
forgo:  pla
        clc
        adc #1
        sta f_al,x
        pla
        adc #0
        sta f_ah,x
        sta R+1
        lda f_al,x
        sta R
        jmp (R)


fsfull: ldx #16                 ; ?OUT OF MEMORY
        jmp (IERROR)
rt_mark:                        ; GOSUB's mark on the FOR stack
        ldx FSP
        cpx #FDEPTH
        bcs fsfull
        inx
        lda #$80
        sta f_kind,x
        stx FSP
        rts

rt_next:
        lda STKEY
        cmp #$7F
        beq nx_stop
        ldx FSP
        beq nx_e
        lda f_vl,x
        sta P
        lda f_vh,x
        sta P+1
        ldy #0
        lda f_kind,x
        bmi nx_e
        ora (P),y
        bne nx_f
        iny
        clc
        lda (P),y
        adc f_sl,x
        sta T
        iny
        lda (P),y
        adc f_sh,x
        bvs nx_f
        sta (P),y
        sta R
        dey
        lda T
        sta (P),y
        lda f_sh,x
        bmi nx_dn
        lda f_ll,x              ; up: over the limit?
        cmp T
        lda f_lh,x
        sbc R
        bvc nx_u
        eor #$80
nx_u:     bmi nx_out
nxback: pla
        pla
        lda f_al,x
        sta R
        lda f_ah,x
        sta R+1
        jmp (R)
nx_dn:    lda T
        cmp f_ll,x
        lda R
        sbc f_lh,x
        bvc nx_w
        eor #$80
nx_w:     bpl nxback
nx_out:   dec FSP
        rts
nx_stop:  ldx #30                 ; ?BREAK
        jmp (IERROR)
nx_e:     ldx #10                 ; ?NEXT WITHOUT FOR
        jmp (IERROR)
nx_f:     jmp rt_nextf

; a loop with a number that is not an integer: limit and step in f_f
slot:   txa                     ; A/Y = f_f + 10 * X
        asl a
        sta T
        asl a
        asl a
        adc T                   ; (24 * 10: under 256)
        adc #<f_f
        ldy #>f_f
        bcc @x
        iny
@x:     rts
rt_forf:
        lda #1
        sta f_kind,x
        jsr slot
        pha
        tya
        pha
        jsr tofac
        pla
        tay
        pla
        pha
        tax
        tya
        pha
        jsr MOVMF               ; the step
        lda #<f_lim
        ldy #>f_lim
        jsr rt_ld
        jsr tofac
        pla
        tay
        pla
        clc
        adc #5
        bcc @1
        iny
@1:     tax
        jsr MOVMF               ; the limit
        ldx FSP
        jmp forgo
rt_nextf:                       ; integers too, when they leave 16 bits
        ldx FSP
        lda f_kind,x
        bne @k
        lda f_sl,x              ; this loop is floating from now on
        sta AL
        lda f_sh,x
        sta AH
        lda #0
        sta AT
        jsr slot
        pha
        tya
        pha
        jsr tofac
        pla
        tay
        pla
        tax
        jsr MOVMF
        ldx FSP
        lda f_ll,x
        sta AL
        lda f_lh,x
        sta AH
        lda #0
        sta AT
        jsr slot
        clc
        adc #5
        bcc @0
        iny
@0:     pha
        tya
        pha
        jsr tofac
        pla
        tay
        pla
        tax
        jsr MOVMF
        ldx FSP
        lda #1
        sta f_kind,x
@k:     lda f_vl,x
        ldy f_vh,x
        jsr rt_ld
        jsr tofac
        ldx FSP
        jsr slot
        sta AD
        sty AD+1
        jsr FADD
        ldx FSP
        lda f_vl,x
        ldy f_vh,x
        jsr rt_st
        ldy #1
        lda (AD),y              ; the step's sign
        sta SG
        clc
        lda AD
        adc #5
        ldy AD+1
        bcc @1
        iny
@1:     jsr FCOMP               ; 1: over the limit, $FF: under
        ldx FSP
        bit SG
        bmi @dn
        cmp #1
        beq @out
@back:  jmp nxback
@dn:    cmp #$FF
        bne @back
@out:   dec FSP
        rts

; TI to the accumulator
rt_ti:  jsr RDTIM               ; A low, X middle, Y high
        sta AL
        stx AH
        lda #0
        sta AT
        cpy #0
        bne @f
        txa
        bmi @f
        rts
@f:     lda AL                  ; 24 bits, turned left until the top is 1
        sta T
        ldx #$98
        tya
        bmi @d
@l:     dex                     ; (not 0: it comes)
        asl T
        rol AH
        rol a
        bpl @l
@d:     and #$7F
        sta tf1+1
        stx tf1
        lda AH
        sta tf1+2
        lda T
        sta tf1+3
        lda #0
        sta tf1+4
        lda #$FF
        sta AT
        lda #<tf1
        ldy #>tf1
        jmp MOVFM

; the text at A/Y, a 0 at its end
rt_prs: sta P
        sty P+1
        ldy #0
@l:     lda (P),y
        beq @x
        jsr CHROUT
        iny
        bne @l
@x:     rts
; the accumulator, as BASIC prints it on the screen
rt_prn: jsr tofac
        jsr FOUT
        ldy #0
@l:     lda $0100,y
        beq @x
        jsr CHROUT
        iny
        bne @l
@x:     jsr crsr
        jmp CHROUT

        .pushseg
        .segment "RBSS"         ; (not zeroed)
tf1:    .res 5
f_lim:  .res 5
f_kind: .res FDEPTH+1
f_vl:   .res FDEPTH+1
f_vh:   .res FDEPTH+1
f_ll:   .res FDEPTH+1
f_lh:   .res FDEPTH+1
f_sl:   .res FDEPTH+1
f_sh:   .res FDEPTH+1
f_al:   .res FDEPTH+1
f_ah:   .res FDEPTH+1
f_f:    .res (FDEPTH+1)*10
        .popseg
