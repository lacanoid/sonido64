; ---- BASIC 7's ROM (c128.inc) ---------------------------------------------
.macro  GATE name, adr          ; name: adr with the ROM in (no flag changed)
name:   sta MMU_LCRC
        jsr adr
        jmp romx
.endmacro
gates0:
romx:   pha
        lda #CR_RAM0
        sta MMU_CR
        pla
        rts
        GATE GIVAYF, B7_GIVAYF
        GATE FOUT, B7_FOUT
        GATE QINT, B7_QINT
        GATE INT, B7_INT
        GATE FPWRT, B7_FPWRT
        GATE SQR, B7_SQR
        GATE EXP, B7_EXP
        GATE LOG, B7_LOG
        GATE COS, B7_COS
        GATE SIN, B7_SIN
        GATE TAN, B7_TAN
        GATE ATN, B7_ATN
        GATE RND, B7_RND
        GATE ROUND, B7_ROUND
FADD:   jsr CONUPK              ; (Z: the FAC is 0, as they want it)
        GATE FADDT, B7_FADDT
FSUB:   jsr CONUPK
        GATE FSUBT, B7_FSUBT
FMULT:  jsr CONUPK
        GATE FMULTT, B7_FMULTT
FDIV:   jsr CONUPK
        GATE FDIVT, B7_FDIVT
FCOMP:  sta $24                 ; the number at A/Y to where the ROM sees it
        sty $25
        ldy #4
@l:     lda ($24),y
        sta fcbuf,y
        dey
        bpl @l
        lda #<fcbuf
        ldy #>fcbuf
        GATE fcomp1, B7_FCOMP
fcbuf:  .res 5
; the number X (low), A (high) printed. (The ROM's LINPRT makes a string of it
; in bank 1 first)
LINPRT: sta FACHO
        stx FACHO+1
        ldx #$90
        sec
        sta MMU_LCRC
        jsr B7_FLOATC
        jsr B7_FOUT
        jsr romx
        ldy #1                  ; (behind the sign's place)
@l:     lda $0100,y
        beq @x
        jsr CHROUT
        iny
        bne @l
@x:     rts
USR7:   lda #0
        sta MMU_CR
        jsr B7_USRPOK
        jmp romx
; the number at TXTPTR; A, C: CHRGOT's
FIN:    php
        pha
        lda TXTPTR
        sta B7_TXTPTR
        lda TXTPTR+1
        sta B7_TXTPTR+1
        ldx #0                  ; (from bank 0)
        pla
        plp
        sta MMU_LCRC
        jsr B7_FIN
        jsr romx
        lda B7_TXTPTR
        sta TXTPTR
        lda B7_TXTPTR+1
        sta TXTPTR+1
        rts
; the number at A/Y to the FAC
MOVFM:  sta $24
        sty $25
        ldy #4
        lda ($24),y
        sta FACHO+3
        dey
        lda ($24),y
        sta FACHO+2
        dey
        lda ($24),y
        sta FACHO+1
        dey
        lda ($24),y
        sta FACSGN
        ora #$80
        sta FACHO
        dey
        lda ($24),y
        sta FACEXP
        sty FACOV
        rts
; to ARG, the signs compared
CONUPK: sta $24
        sty $25
        ldy #4
        lda ($24),y
        sta ARGHO+3
        dey
        lda ($24),y
        sta ARGHO+2
        dey
        lda ($24),y
        sta ARGHO+1
        dey
        lda ($24),y
        sta ARGSGN
        eor FACSGN
        sta ARISGN
        lda ARGSGN
        ora #$80
        sta ARGHO
        dey
        lda ($24),y
        sta ARGEXP
        lda FACEXP
        rts
; the FAC, rounded, to X/Y
MOVMF:  stx B7_INDEX2
        sty B7_INDEX2+1
        bit FACOV
        bpl @r
        jsr ROUND
@r:     ldx B7_INDEX2
        stx $24
        ldy B7_INDEX2+1
        sty $25
        ldy #4
        lda FACHO+3
        sta ($24),y
        dey
        lda FACHO+2
        sta ($24),y
        dey
        lda FACHO+1
        sta ($24),y
        dey
        lda FACSGN
        ora #$7F
        and FACHO
        sta ($24),y
        dey
        lda FACEXP
        sta ($24),y
        sty FACOV
        rts
NEGOP:  lda FACEXP
        beq @x
        lda FACSGN
        eor #$FF
        sta FACSGN
@x:     rts
ABS:    lsr FACSGN
        rts
SIGN:   lda FACEXP
        beq @x
        lda FACSGN
        asl a
        lda #$FF
        bcs @x
        lda #1
@x:     rts
; the ROM's byte at P, P on; N
rdp:    ldy #0
        sta MMU_LCRC
        lda (P),y
        inc P
        bne @1
        inc P+1
@1:     pha
        lda #CR_RAM0
        sta MMU_CR
        pla
        rts
; the ROM's byte at WP + Y (the words): A; N, Z
kwrd:   sta MMU_LCRC
        lda (WP),y
        jmp romx
; IERROR's way to us, and RESTORE's in a program at $4001 (mk_main): the ROM is
; in, and may be where the rest of us is
herr0:  lda #CR_RAM0
        sta MMU_CR
        jmp herr
nmi0:   lda #CR_RAM0
        sta MMU_CR
        jmp $FFFF               ; (rt_nmi)
; BASIC's statements from its TXTPTR on (rt7.inc, rt_rom). No RTS from there:
; an assignment leaves bank 1 in. Behind the line stands the end of a program
; (0 0 0), so BASIC comes to READY, IERROR's way, with Y 2: herr ends it with RTS
b7run:  sta MMU_LCRC
        jmp B7_GONE
b7quiet: lda #0                 ; (the I/O in)
        sta MMU_CR
        jsr B7_SNDINI
        jsr B7_SPRINI
        jmp romx
CHRGET: inc TXTPTR
        bne *+4
        inc TXTPTR+1
        jmp CHRGOT
cgcode: lda $FFFF               ; CHRGOT, at its place
        cmp #':'
        bcs @x
        cmp #' '
        bne *+5
        jmp CHRGET
        sec
        sbc #'0'
        sec
        sbc #$D0
@x:     rts
cgend:
; ---- bank 1 in the REU's place: the editor and the source wait there while
; the program is compiled and runs, at the same addresses ---------------------
cplp:   sta MMU_LCRA            ; (run at CPLOOP, which both banks see)
        lda (LNK),y
        sta MMU_LCRB
        sta (LNP2),y
        iny
        bne cplp
        sta MMU_LCRA            ; (bank 0 again: we are there)
        rts
cplpe:
LNP2    = $71                   ; (behind the loop)
; A pages from LNK to LNP2; C: bank 0 to 1, else 1 to 0
cpages: pha
        jsr cpinst
        pla
        tax
        ldy #0
@p:     jsr CPLOOP
        inc LNK+1
        inc LNP2+1
        dex
        bne @p
        lda #CR_RAM0
        sta MMU_CR
        rts
cpinst: ldx #cplpe-cplp-1       ; (the loop to its place)
@c:     lda cplp,x
        sta CPLOOP,x
        dex
        bpl @c
        bcs @o
        lda #<MMU_LCRB
        sta CPLOOP+1
        lda #<MMU_LCRA
        sta CPLOOP+6
@o:     rts
; all from morg to the source's end
rout:   sec
        jsr rall
        lda #1
        sta reuout
        clc
        rts
rback:  lda gon
        bne gback
        lda reuout
        beq rbx
        lda #0
        sta reuout
        clc
rall:   php
        lda LNK                 ; (the runtime's R: kept)
        pha
        lda LNK+1
        pha
        lda #0
        sta LNK
        sta LNP2
        ldx morg+1
        stx LNK+1
        stx LNP2+1
        sec
        lda srce+1
        sbc morg+1
        tax
        inx
        txa
        tsx
        ldy $0103,x
        sty rallp
        lsr rallp               ; (C as it was)
        jsr cpages
        pla
        sta LNK+1
        pla
        sta LNK
        plp
rbx:    rts
rallp:  .byte 0
; RUN "NAME" is over: the pages from A to BASTOP again (fe.asm, kpback)
rfetch: sta LNK+1
        sta LNP2+1
        lda #0
        sta LNK
        sta LNP2
        sec
        lda #>BASTOP
        sbc LNK+1
        clc
        jmp cpages
; the source's line at LNK (there) to LINEB; LNK = LINEB
rline:  lda #<LINEB
        sta LNP2
        lda #>LINEB
        sta LNP2+1
        lda #1
        clc
        jsr cpages
        lda #<LINEB
        sta LNK
        lda #>LINEB
        sta LNK+1
        rts
; RUN in the editor, a program that draws: the runtime is at $4001 (grun.asm
; ), this its copy below $4000. $1C00 to rt_end from bank 1, then on in
; rback at its own place, for who called us there. (Only the copy comes here)
gback:  lda #0
        sta GRAPHM
        sta LNK
        sta LNP2
        lda #$1C
        sta LNK+1
        sta LNP2+1
        lda #>RUNB+$20-$1C-$24  ; (RUNB is the moved one's)
        clc
        jsr cpages
        lda gnmi
        sta NMINV
        lda gnmi+1
        sta NMINV+1
        lda g76
        sta B7_GRAPHIC
        pla
        tax
        pla
        cmp #$20                ; (a gate: $1600 higher at its own place)
        bcs @u
        adc #$16
        bne @p
@u:     sbc #$24
@p:     pha
        txa
        pha
        jmp rback+$1600
gon:    .byte 0                 ; 1: so it is
g76:    .byte 0
gnmi:   .word 0
rnmi:   jsr rback
        jmp (nmiv)
gates9:
