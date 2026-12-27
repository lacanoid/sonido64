; BASCOMP's runtime against BASIC's own arithmetic: every pair of the numbers
; at tv, by + - * / INT(/) and compared, the same to the last bit; the
; loop limits. Prints how many differ (0). fv: the same numbers, floating.
        .include "rom.inc"
        .segment "LOADADDR"
        .word $0801
        .code
        .word nl
        .word 10
        .byte $9E, "2061", 0
nl:     .word 0
        jmp start
        .include "rt.inc"
NV      = (fv - tv) / 5
.macro  PTR base, i             ; A/Y = base + 5 * i
        ldx i
        clc
        lda t5l,x
        adc #<(base)
        pha
        lda t5h,x
        adc #>(base)
        tay
        pla
.endmacro
start:  jsr rt_init
        lda #0
        sta op
@o:     lda #0
        sta ia
        sta bad
        sta bad+1
        sta cnt
        sta cnt+1
@a:     lda #0
        sta ib
@b:     lda op
        cmp #3
        bcc @do
        cmp #5
        beq @do
        lda ib                  ; not / 0
        beq @skip
@do:    inc cnt
        bne :+
        inc cnt+1
:       jsr one
        beq @skip
        inc bad
        bne @skip
        inc bad+1
@skip:  inc ib
        lda ib
        cmp #NV
        bne @b
        inc ia
        lda ia
        cmp #NV
        bne @a
        ldx op
        lda names,x
        jsr CHROUT
        lda #' '
        jsr CHROUT
        ldx cnt
        lda cnt+1
        jsr LINPRT
        lda #' '
        jsr CHROUT
        lda #'B'
        jsr CHROUT
        ldx bad
        lda bad+1
        jsr LINPRT
        lda bad
        ora bad+1
        beq :+
        lda #' '
        jsr CHROUT
        ldx ba
        lda #0
        jsr LINPRT
        lda #','
        jsr CHROUT
        ldx bb
        lda #0
        jsr LINPRT
:       lda #13
        jsr CHROUT
        inc op
        lda op
        cmp #6
        bne @o1
        rts
@o1:    jmp @o

one:    PTR tv, ia              ; ours
        jsr rt_ld
        lda op
        asl a
        tax
        lda ours,x
        sta jm+1
        lda ours+1,x
        sta jm+2
        PTR tv, ib
jm:     jsr rt_add
        sta res
        lda op
        cmp #5
        beq cmp5
        lda AT                  ; an integer must be one BASIC would have
        jsr tofac
        ldx #<mine
        ldy #>mine
        jsr MOVMF
        PTR fv, ib              ; BASIC's: right number in FAC, left in memory
        jsr MOVFM
        lda op
        asl a
        tax
        lda roms,x
        sta jr+1
        lda roms+1,x
        sta jr+2
        PTR fv, ia
jr:     jsr FADD
        lda op
        cmp #4
        bne @n
        jsr INT
@n:     ldx #<his
        ldy #>his
        jsr MOVMF
        ldy #0
        lda mine
        cmp his
        bne bad5
        cmp #0
        beq ok5                 ; both 0
        ldy #4
@l:     lda mine,y
        cmp his,y
        bne bad5
        dey
        bne @l
ok5:    lda #0
        rts
cmp5:   PTR fv, ia
        jsr MOVFM
        PTR fv, ib
        jsr FCOMP
        cmp res
        beq ok5
bad5:   lda ia
        sta ba
        lda ib
        sta bb
        lda #1
        rts

ours:   .word rt_add, rt_sub, rt_mul, rt_div, rt_idiv, rt_cmp
roms:   .word FADD, FSUB, FMULT, FDIV, FDIV, 0
names:  .byte "+-*/IC"
op:     .byte 0
ia:     .byte 0
ib:     .byte 0
ba:     .byte 0
bb:     .byte 0
res:    .byte 0
bad:    .word 0
cnt:    .word 0
mine:   .res 5
his:    .res 5
t5l:    .repeat 48, i
        .byte <(i*5)
        .endrepeat
t5h:    .repeat 48, i
        .byte >(i*5)
        .endrepeat
tv:
        .byte 0, 0, 0, 0, 0
        .byte 0, 1, 0, 0, 0
        .byte 0, 255, 255, 0, 0
        .byte 0, 2, 0, 0, 0
        .byte 0, 254, 255, 0, 0
        .byte 0, 3, 0, 0, 0
        .byte 0, 7, 0, 0, 0
        .byte 0, 249, 255, 0, 0
        .byte 0, 10, 0, 0, 0
        .byte 0, 15, 0, 0, 0
        .byte 0, 40, 0, 0, 0
        .byte 0, 100, 0, 0, 0
        .byte 0, 181, 0, 0, 0
        .byte 0, 182, 0, 0, 0
        .byte 0, 74, 255, 0, 0
        .byte 0, 255, 0, 0, 0
        .byte 0, 0, 1, 0, 0
        .byte 0, 0, 255, 0, 0
        .byte 0, 1, 1, 0, 0
        .byte 0, 232, 3, 0, 0
        .byte 0, 0, 16, 0, 0
        .byte 0, 0, 64, 0, 0
        .byte 0, 0, 192, 0, 0
        .byte 0, 48, 117, 0, 0
        .byte 0, 254, 127, 0, 0
        .byte 0, 255, 127, 0, 0
        .byte 0, 1, 128, 0, 0
        .byte 0, 0, 128, 0, 0
        .byte 144, 0, 0, 0, 0
        .byte 144, 28, 64, 0, 0
        .byte 144, 127, 255, 0, 0
        .byte 145, 0, 0, 0, 0
        .byte 144, 128, 1, 0, 0
        .byte 148, 116, 36, 0, 0
        .byte 128, 0, 0, 0, 0
        .byte 128, 128, 0, 0, 0
        .byte 129, 64, 0, 0, 0
        .byte 131, 232, 0, 0, 0
        .byte 127, 42, 170, 170, 171
        .byte 112, 39, 197, 172, 71
        .byte 168, 104, 212, 165, 16
fv:
        .byte 0, 0, 0, 0, 0
        .byte 129, 0, 0, 0, 0
        .byte 129, 128, 0, 0, 0
        .byte 130, 0, 0, 0, 0
        .byte 130, 128, 0, 0, 0
        .byte 130, 64, 0, 0, 0
        .byte 131, 96, 0, 0, 0
        .byte 131, 224, 0, 0, 0
        .byte 132, 32, 0, 0, 0
        .byte 132, 112, 0, 0, 0
        .byte 134, 32, 0, 0, 0
        .byte 135, 72, 0, 0, 0
        .byte 136, 53, 0, 0, 0
        .byte 136, 54, 0, 0, 0
        .byte 136, 182, 0, 0, 0
        .byte 136, 127, 0, 0, 0
        .byte 137, 0, 0, 0, 0
        .byte 137, 128, 0, 0, 0
        .byte 137, 0, 128, 0, 0
        .byte 138, 122, 0, 0, 0
        .byte 141, 0, 0, 0, 0
        .byte 143, 0, 0, 0, 0
        .byte 143, 128, 0, 0, 0
        .byte 143, 106, 96, 0, 0
        .byte 143, 127, 252, 0, 0
        .byte 143, 127, 254, 0, 0
        .byte 143, 255, 254, 0, 0
        .byte 144, 128, 0, 0, 0
        .byte 144, 0, 0, 0, 0
        .byte 144, 28, 64, 0, 0
        .byte 144, 127, 255, 0, 0
        .byte 145, 0, 0, 0, 0
        .byte 144, 128, 1, 0, 0
        .byte 148, 116, 36, 0, 0
        .byte 128, 0, 0, 0, 0
        .byte 128, 128, 0, 0, 0
        .byte 129, 64, 0, 0, 0
        .byte 131, 232, 0, 0, 0
        .byte 127, 42, 170, 170, 171
        .byte 112, 39, 197, 172, 71
        .byte 168, 104, 212, 165, 16
