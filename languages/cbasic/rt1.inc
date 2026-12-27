; CBASIC's runtime, the rest of step 1 (docs/CBASIC.md): on rt.inc's
; numbers. The compiler (cbasic.s) writes calls to these.

AP      = $14                   ; an address kept while the value is worked
                                ; out (LINNUM: the interpreter's, not running)

.macro  RESULT                  ; the accumulator is in FAC now
        lda #$FF
        sta AT
.endmacro

; the constant A (low), Y (high)
rt_ldi: sta AL
        sty AH
        lda #0
        sta AT
        rts

rt_neg: lda AT
        bne @f
        sec
        sbc AL                  ; (A = 0)
        tax
        lda #0
        sbc AH
        bvs @o                  ; -(-32768)
        stx AL
        sta AH
        rts
@o:     jsr tofac
@f:     jmp NEGOP

; AND, OR, NOT: 16-bit integers, as BASIC's
rt_toi: lda AT                  ; the accumulator to an integer: the floor,
        beq @x                  ; -32768 to 32767
        jsr rt_int
        lda AT
        beq @x
        lda FACEXP              ; -32768 itself stays floating in rt_int
        cmp #$90
        bne @e
        lda FACSGN
        bpl @e
        lda FACHO
        cmp #$80
        bne @e
        lda FACHO+1
        bne @e
        sta AL
        sta AT
        lda #$80
        sta AH
@x:     rts
@e:     jmp iqerr

; the accumulator and the number at A/Y as integers: M, the accumulator
twoint: pha
        tya
        pha
        jsr rt_toi
        lda AL
        sta M
        lda AH
        sta M+1
        pla
        tay
        pla
        jsr rt_ld
        jmp rt_toi
rt_and: jsr twoint
        lda M
        and AL
        sta AL
        lda M+1
        and AH
        sta AH
        rts
rt_or:  jsr twoint
        lda M
        ora AL
        sta AL
        lda M+1
        ora AH
        sta AH
        rts
rt_not: jsr rt_toi
        lda AL
        eor #$FF
        sta AL
        lda AH
        eor #$FF
        sta AH
        rts

; after rt_cmp (A = 0, 1 greater, $FF less): -1 true, 0 false, and Z
rt_gt:  cmp #1
        beq true
        bne false
rt_eq:  cmp #0
        beq true
        bne false
rt_ge:  cmp #$FF
        bne true
        beq false
rt_lt:  cmp #$FF
        beq true
        bne false
rt_ne:  cmp #0
        bne true
        beq false
rt_le:  cmp #1
        beq false
true:   ldx #$FF
        .byte $2C
false:  ldx #0
        lda #0
        sta AT
        stx AL
        stx AH
        txa
        rts

rt_tst: lda AT                  ; Z: the accumulator is 0
        bne @f
        lda AL
        ora AH
        rts
@f:     lda FACEXP
        rts

rt_pow: sta P
        sty P+1
        jsr twofac
        lda #<tf1
        ldy #>tf1
        jsr CONUPK
        lda FACEXP
        jmp FPWRT

rt_sgn: lda AT
        bne @f
        lda AH
        bmi @m
        ora AL
        beq @s
        lda #1
@s:     sta AL
        lda #0
        sta AH
        rts
@m:     lda #$FF
        sta AL
        sta AH
        rts
@f:     jsr SIGN
        sta AL
        ldx #0
        stx AT
        cmp #$80
        bcc @p
        dex
@p:     stx AH
        rts

rt_abs: lda AT
        bne @f
        lda AH
        bpl @x
        jmp rt_neg
@x:     rts
@f:     jmp ABS

rt_peek:                        ; the byte at AD
        ldy #0
        lda (AD),y
rt_lda: sta AL                  ; the byte A
        lda #0
        sta AH
        sta AT
        rts

rt_ada: lda AD                  ; POKE's address kept, and back
        sta AP
        lda AD+1
        sta AP+1
        rts
rt_pok: jsr rt_byte
        ldy #0
        sta (AP),y
        rts

rt_sti: sta AP                  ; to an integer variable
        sty AP+1
        jsr rt_toi
        lda AP
        ldy AP+1
        jmp rt_st

; an element of the array whose pointer is at A/Y, the index in the
; accumulator: to P (rt_elem), read (rt_ell), kept in AP to be set (rt_els)
rt_elem:
        sta P
        sty P+1
        ldy #1
        lda (P),y
        beq @new
        tax
        dey
        lda (P),y
        stx T
        ldy T
        jmp rt_idx
@new:   jsr rt_toi              ; not DIMed: 0 to 10
        lda AL
        pha
        lda AH
        pha
        lda #10
        ldy #0
        jsr rt_ldi
        lda P
        pha
        lda P+1
        pha
        jsr dimp
        pla
        sta P+1
        pla
        sta P
        pla
        sta AH
        pla
        sta AL
        lda P
        ldy P+1
        jmp rt_elem
rt_ell: jsr rt_elem
        jmp rt_ldp
rt_els: jsr rt_elem
        sta AP
        sty AP+1
        rts
rt_sta: lda AP
        ldy AP+1
        jmp rt_st
rt_stai:
        jsr rt_toi
        jmp rt_sta

; DIM: the array's pointer at A/Y, the last index in the accumulator
rt_dim: sta P
        sty P+1
        ldy #1
        lda (P),y
        beq dimp
        ldx #18                 ; ?REDIM'D ARRAY
        jmp (IERROR)
dimp:   jsr rt_toi
        lda AH
        bpl *+5
        jmp @q
        inc AL                  ; the count
        bne @1
        inc AH
@1:     lda AL                  ; * 5 + 2
        sta N
        lda AH
        asl N
        rol a
        bcs @m
        asl N
        rol a
        bcs @m
        sta N+1
        lda N
        adc AL
        sta N
        lda N+1
        adc AH
        bcs @m
        sta N+1
        lda N
        adc #2
        sta N
        bcc @2
        inc N+1
        beq @m
@2:     ldy #0
        lda heap
        sta (P),y
        sta R
        iny
        lda heap+1
        sta (P),y
        sta R+1
        clc
        lda heap
        adc N
        sta heap
        lda heap+1
        adc N+1
        bcs @m
        sta heap+1
        lda heap
        cmp htop
        lda heap+1
        sbc htop+1
        bcs @m
        ldy #0                  ; the count, then zeros
        lda AL
        sta (R),y
        iny
        lda AH
        sta (R),y
        iny
        ldx N+1
        beq @r
        lda #0
@c:     sta (R),y               ; whole pages
        iny
        bne @c
        inc R+1
        dex
        bne @c
@r:     cpy N                   ; the rest
        beq @z
        lda #0
        sta (R),y
        iny
        bne @r
@z:     rts
@q:     jmp iqerr
@m:     ldx #16                 ; ?OUT OF MEMORY
        jmp (IERROR)

; GOSUB is over: its mark and the loops opened since are dropped
rt_unmark:
        ldx FSP
@l:     beq @x
        lda f_kind,x
        dex
        cmp #$80
        bne @l1
        stx FSP
@x:     rts
@l1:    cpx #0
        jmp @l

; NEXT with its variable at A/Y: that loop, the ones inside it dropped
rt_nextv:
        sta P
        sty P+1
        ldx FSP
@l:     beq @e
        lda f_kind,x
        bmi @e
        lda f_vl,x
        cmp P
        bne @n
        lda f_vh,x
        cmp P+1
        beq @g
@n:     dex
        jmp @l
@g:     stx FSP
        jmp rt_next
@e:     ldx #10                 ; ?NEXT WITHOUT FOR
        jmp (IERROR)

rt_brk: lda STKEY               ; before a jump back: RUN/STOP?
        cmp #$7F
        beq @s
        rts
@s:     jmp nx_stop

rt_status:
        lda STATUS
        jmp rt_lda

; the text behind the call, a 0 at its end
rt_ptxt:
        pla
        sta P
        pla
        sta P+1
        ldy #0
@l:     inc P
        bne @1
        inc P+1
@1:     lda (P),y
        beq @x
        jsr CHROUT
        ldy #0
        beq @l
@x:     lda P+1
        pha
        lda P
        pha
        rts
rt_cr:  lda #13
        jmp CHROUT
rt_chr: jsr rt_byte
        jmp CHROUT
rt_tab: jsr rt_byte             ; TAB(: cursor right to the column
        sta T
        sec
        jsr PLOT
        tya
        eor #$FF
        sec
        adc T
        bcs spcs
        rts
rt_spc: jsr rt_byte
spcs:   tax
@l:     beq @x
        lda #$1D
        jsr CHROUT
        dex
        jmp @l
@x:     rts
rt_comma:                       ; to the next tenth column
        sec
        jsr PLOT
        tya
        sec
@l:     sbc #10
        bcs @l
        eor #$FF
        adc #1
        bne spcs
        rts
heap:   .word 0
htop:   .word 0
